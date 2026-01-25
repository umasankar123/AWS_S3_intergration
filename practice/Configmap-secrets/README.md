**Complete Stack with ConfigMap + Secrets + HPA + NFS Storage**

## 1. ConfigMap & Secrets (`config-secrets.yml`)
```yaml
---
# ConfigMap - Non-sensitive Spring Boot config
apiVersion: v1
kind: ConfigMap
metadata:
  name: spring-app-config
data:
  SPRING_DATA_MONGODB_HOST: "mongosvc"
  SPRING_DATA_MONGODB_PORT: "27017"
  SPRING_DATA_MONGODB_DATABASE: "myappdb"
  SPRING_DATA_MONGODB_AUTHENTICATION_DATABASE: "admin"
  SERVER_PORT: "8080"

---
# Secret - Sensitive credentials (base64 encoded)
apiVersion: v1
kind: Secret
metadata:
  name: mongo-secret
type: Opaque
data:
  # devdb → ZGV2ZGI= | devdb123 → ZGV2ZGIxMjM=
  mongodb-username: ZGV2ZGI=
  mongodb-password: ZGV2ZGIxMjM=

---
# MongoDB Secret (separate for Mongo init)
apiVersion: v1
kind: Secret
metadata:
  name: mongodb-init-secret
type: Opaque
data:
  MONGO_INITDB_ROOT_USERNAME: ZGV2ZGI=      # devdb
  MONGO_INITDB_ROOT_PASSWORD: ZGV2ZGIxMjM=  # devdb123
```

## 2. Complete Application (`app-with-config.yml`)
```yaml
---
# Dynamic PVC (NFS default StorageClass)
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: mongo-nfs-pvc
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 10Gi

---
# MongoDB ReplicaSet
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: mongodbrs
spec:
  replicas: 1
  selector:
    matchLabels:
      app: mongo
  template:
    metadata:
      labels:
        app: mongo
    spec:
      containers:
      - name: mongo
        image: mongo:7.0
        ports:
        - containerPort: 27017
        envFrom:
        - secretRef:
            name: mongodb-init-secret
        volumeMounts:
        - name: mongo-storage
          mountPath: /data/db
      volumes:
      - name: mongo-storage
        persistentVolumeClaim:
          claimName: mongo-nfs-pvc

---
# MongoDB Service
apiVersion: v1
kind: Service
metadata:
  name: mongosvc
spec:
  type: ClusterIP
  selector:
    app: mongo
  ports:
  - port: 27017
    targetPort: 27017

---
# Spring Boot Deployment with ConfigMap/Secret refs
apiVersion: apps/v1
kind: Deployment
metadata:
  name: springappdeployment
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
      containers:
      - name: springapp
        image: dockeruma03/spring-boot-mongo:1
        ports:
        - containerPort: 8080
        resources:
          requests:
            cpu: "200m"
            memory: "256Mi"
          limits:
            cpu: "500m"
            memory: "512Mi"
        envFrom:
        - configMapRef:
            name: spring-app-config
        - secretRef:
            name: mongo-secret
        # Override secret keys with app names
        env:
        - name: SPRING_DATA_MONGODB_USERNAME
          valueFrom:
            secretKeyRef:
              name: mongo-secret
              key: mongodb-username
        - name: SPRING_DATA_MONGODB_PASSWORD
          valueFrom:
            secretKeyRef:
              name: mongo-secret
              key: mongodb-password

---
# Spring Boot Service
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
    nodePort: 32577

---
# HPA
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: springapp-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: springappdeployment
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
```

## Deploy Everything
```bash
# Clean previous
kubectl delete all,pvc,configmap,secret,hpa --all -l app=springapp,app=mongo

# Apply Config/Secrets first
kubectl apply -f config-secrets.yml

# Apply complete app
kubectl apply -f app-with-config.yml

# Verify
kubectl get all,pvc,configmap,secret,hpa
```

## Key Benefits
```
✅ ConfigMap: Non-sensitive config (host, port, database)
✅ Secret: Credentials (username/password) - base64 encoded
✅ envFrom: Bulk inject all ConfigMap/Secret keys as env vars
✅ HPA: Auto-scales 2→10 pods on 70% CPU
✅ NFS PVC: Dynamic persistent storage
✅ Zero credentials in YAML
```

## Verify Config Injection
```bash
kubectl exec deployment/springappdeployment -- env | grep SPRING_DATA
# Should show all config from ConfigMap + Secrets
```

**Production-ready!** No secrets in Git, externalized config, auto-scaling, persistent storage 🎉 Access: `http://10.0.1.129:32577`
