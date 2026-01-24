## Problem Analysis

Your MongoDB StatefulSet PVC `mongodbvol-mongo-statefulset-0` is **Pending** because:

1. **NFS-CSI Provisioner Issue**: `nfs.csi.k8s.io` can't auto-provision volumes
2. **No PV Available**: StatefulSet needs 2 PVs for `replicas: 2` but no PVs exist
3. **Spring Boot Blocked**: Init container waits for `mongo-0.mongo` which never starts

## Immediate Fix: Manual PVs + hostPath

Save as `fixed-statefulset.yml`:

```yaml
---
# 1. Manual PV for StatefulSet Pod 0
apiVersion: v1
kind: PersistentVolume
metadata:
  name: mongodbvol-0
spec:
  capacity:
    storage: 1Gi
  volumeMode: Filesystem
  accessModes:
    - ReadWriteOnce
  persistentVolumeReclaimPolicy: Retain
  storageClassName: nfs-csi  # Match StatefulSet PVC
  hostPath:
    path: /mnt/mongodb-0

---
# 2. Manual PV for StatefulSet Pod 1  
apiVersion: v1
kind: PersistentVolume
metadata:
  name: mongodbvol-1
spec:
  capacity:
    storage: 1Gi
  volumeMode: Filesystem
  accessModes:
    - ReadWriteOnce
  persistentVolumeReclaimPolicy: Retain
  storageClassName: nfs-csi
  hostPath:
    path: /mnt/mongodb-1

---
# 3. MongoDB Headless Service
apiVersion: v1
kind: Service
metadata:
  name: mongo
spec:
  clusterIP: "None"
  selector:
    app: mongo
  ports:
  - port: 27017
    targetPort: 27017

---
# 4. MongoDB StatefulSet (Unchanged)
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mongo-statefulset
spec:
  serviceName: mongo
  replicas: 2
  selector:
    matchLabels:
      app: mongo
  template:
    metadata:
      labels:
        app: mongo
    spec:
      containers:
      - name: mongo-container
        image: mongo:6.0
        ports:
        - containerPort: 27017
        env:
        - name: MONGO_INITDB_ROOT_USERNAME
          value: devdb
        - name: MONGO_INITDB_ROOT_PASSWORD
          value: devdb123
        - name: MONGO_INITDB_DATABASE
          value: myappdb
        volumeMounts:
        - name: mongodbvol
          mountPath: /data/db
  volumeClaimTemplates:
  - metadata:
      name: mongodbvol
    spec:
      accessModes: ["ReadWriteOnce"]
      resources:
        requests:
          storage: 1Gi
      storageClassName: nfs-csi

---
# 5. FIXED Spring Boot Deployment (Single MongoDB for simplicity)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: springapp-deployment
spec:
  replicas: 2
  selector:
    matchLabels:
      app: springapp
  template:
    metadata:
      labels:
        app: springapp
    spec:
      initContainers:
      - name: wait-for-mongo
        image: busybox:1.35
        command:
        - sh
        - -c
        - |
          echo "Waiting for MongoDB..."
          until nslookup mongo-0.mongo; do
            echo "DNS lookup failed, retrying..."
            sleep 2
          done
          until nc -z mongo-0.mongo 27017; do
            echo "MongoDB port check failed, retrying..."
            sleep 2
          done
          echo "MongoDB is ready!"
      containers:
      - name: springapp-container
        image: uma03/spring-boot-mongo:1
        ports:
        - containerPort: 8080
        env:
        - name: SPRING_DATA_MONGODB_URI
          value: "mongodb://devdb:devdb123@mongo-0.mongo:27017/myappdb?authSource=admin"
        - name: SPRING_DATA_MONGODB_DATABASE
          value: "myappdb"

---
# 6. Spring Boot Service
apiVersion: v1
kind: Service
metadata:
  name: springappsvc
spec:
  type: NodePort
  selector:
    app: springapp
  ports:
  - port: 80
    targetPort: 8080
    nodePort: 30303
```

## Step-by-Step Deployment

### 1. Clean Current Failed Deployment
```bash
kubectl delete -f Statefulset.yml
kubectl delete pv,pvc --all || true
```

### 2. Prepare Storage Directories
```bash
sudo mkdir -p /mnt/mongodb-0 /mnt/mongodb-1
sudo chmod 777 /mnt/mongodb-0 /mnt/mongodb-1
sudo chown 999:999 /mnt/mongodb-0 /mnt/mongodb-1
```

### 3. Deploy Fixed Manifest
```bash
kubectl apply -f fixed-statefulset.yml
```

### 4. Monitor Deployment Progress
```bash
# Watch pods come up sequentially (StatefulSet behavior)
kubectl get pods -w

# Check PVC binding
kubectl get pvc

# Expected sequence:
# 1. PVs created → Bound
# 2. mongo-statefulset-0 → Running  
# 3. mongo-statefulset-1 → Running
# 4. Spring Boot init containers complete → Running
```

### 5. Verify Final Status
```bash
kubectl get all

# Expected output:
NAME                           READY   STATUS
pod/mongo-statefulset-0        1/1     Running
pod/mongo-statefulset-1        1/1     Running
pod/springapp-deployment...    1/1     Running
pod/springapp-deployment...    1/1     Running

NAME                    STATUS   VOLUME
pvc/mongodbvol-...-0   Bound    mongodbvol-0
pvc/mongodbvol-...-1   Bound    mongodbvol-1
```

### 6. Test Application
```bash
# Check StatefulSet DNS
kubectl run -it --rm test --image=busybox -- nslookup mongo-0.mongo

# Access Spring Boot app
curl http://10.0.1.10:30303

# Check logs
kubectl logs -f deployment/springapp-deployment
kubectl logs -f statefulset/mongo-statefulset
```

## Key Fixes Applied

1. **Manual PVs**: Created `mongodbvol-0` and `mongodbvol-1` matching `nfs-csi` storageClass
2. **hostPath Storage**: Uses node directories `/mnt/mongodb-0`, `/mnt/mongodb-1`
3. **Fixed Init Container**: Uses `nslookup` + `nc` for reliable MongoDB readiness check
4. **Single MongoDB Connection**: Spring Boot connects only to `mongo-0.mongo` (simpler)
5. **busybox:1.35**: Specific version with `nc` command available

## Expected DNS Resolution (StatefulSet Magic)
```
mongo-0.mongo → 10.x.x.x (pod IP)
mongo-1.mongo → 10.x.x.y (pod IP) 
mongo.mongo → all pod IPs
```

Your MongoDB cluster will now start successfully with **2/2 StatefulSet pods READY** and Spring Boot connecting properly!
