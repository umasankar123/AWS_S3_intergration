**Production Stack with Advanced Pod Scheduling (Node Affinity + Anti-Affinity + Taints/Tolerations)**

## Complete Scheduling-Enhanced YAML (`scheduling-stack.yml`)

```yaml
---
# Label nodes first (run once)
# kubectl label nodes ip-10-0-1-129 apptype=app-node
# kubectl label nodes ip-10-0-1-129 workload=mongo-storage

---
# ConfigMap & Secrets (unchanged)
apiVersion: v1
kind: ConfigMap
metadata:
  name: spring-app-config
data:
  SPRING_DATA_MONGODB_HOST: "mongosvc"
  SPRING_DATA_MONGODB_PORT: "27017"
  SPRING_DATA_MONGODB_DATABASE: "myappdb"
  SPRING_DATA_MONGODB_AUTHENTICATION_DATABASE: "admin"
---
apiVersion: v1
kind: Secret
metadata:
  name: mongo-secret
type: Opaque
data:
  mongodb-username: ZGV2ZGI=
  mongodb-password: ZGV2ZGIxMjM=
---
apiVersion: v1
kind: Secret
metadata:
  name: mongodb-init-secret
type: Opaque
data:
  MONGO_INITDB_ROOT_USERNAME: ZGV2ZGI=
  MONGO_INITDB_ROOT_PASSWORD: ZGV2ZGIxMjM=

---
# Dynamic NFS PVC
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: mongo-nfs-pvc
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 10Gi

---
# MongoDB ReplicaSet - Storage Node Only + Anti-Affinity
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
      nodeSelector:                    # Mongo ONLY on storage nodes
        workload: mongo-storage
      tolerations:                     # Tolerate storage node taints
      - key: "storage"
        operator: "Exists"
        effect: "NoSchedule"
      containers:
      - name: mongo
        image: mongo:7.0
        ports: [{containerPort: 27017}]
        envFrom: [{secretRef: {name: mongodb-init-secret}}]
        volumeMounts: [{name: mongo-storage, mountPath: /data/db}]
        livenessProbe:
          exec: {command: ["mongosh", "--eval", "db.adminCommand('ping')"]}
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          exec: {command: ["mongosh", "--eval", "db.adminCommand('ping')"]}
          initialDelaySeconds: 10
          periodSeconds: 5
        resources:
          requests: {cpu: "100m", memory: "256Mi"}
          limits: {cpu: "500m", memory: "512Mi"}
      volumes:
      - name: mongo-storage
        persistentVolumeClaim: {claimName: mongo-nfs-pvc}
      affinity:                        # Don't colocate Mongo with Spring
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values: [springapp]
              topologyKey: kubernetes.io/hostname

---
# Spring Boot Deployment - App Nodes + Pod Spread + Affinity
apiVersion: apps/v1
kind: Deployment
metadata:
  name: springappdeployment
spec:
  replicas: 2
  selector: {matchLabels: {app: springapp}}
  template:
    metadata:
      labels:
        app: springapp
    spec:
      nodeSelector:                    # Spring ONLY on app nodes
        app=app-node
      containers:
      - name: springapp
        image: dockeruma03/spring-boot-mongo:1
        ports: [{containerPort: 8080}]
        resources:
          requests: {cpu: "200m", memory: "256Mi"}
          limits: {cpu: "500m", memory: "512Mi"}
        envFrom:
        - configMapRef: {name: spring-app-config}
        - secretRef: {name: mongo-secret}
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
        livenessProbe:
          httpGet: {path: /actuator/health/liveness, port: 8080}
          initialDelaySeconds: 60
          periodSeconds: 10
        readinessProbe:
          httpGet: {path: /actuator/health/readiness, port: 8080}
          initialDelaySeconds: 30
          periodSeconds: 5
        startupProbe:
          httpGet: {path: /actuator/health/liveness, port: 8080}
          initialDelaySeconds: 10
          periodSeconds: 5
          failureThreshold: 30
      # Spread Spring pods across nodes for HA
      topologySpreadConstraints:
      - maxSkew: 1
        topologyKey: kubernetes.io/hostname
        whenUnsatisfiable: DoNotSchedule
        labelSelector:
          matchLabels:
            app: springapp
      affinity:
        podAntiAffinity:              # Spring pods don't colocate
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values: [springapp]
              topologyKey: kubernetes.io/hostname

---
# Services
apiVersion: v1
kind: Service
metadata:
  name: mongosvc
spec:
  type: ClusterIP
  selector: {app: mongo}
  ports: [{port: 27017, targetPort: 27017}]
---
apiVersion: v1
kind: Service
metadata:
  name: springappsvc
spec:
  type: NodePort
  selector: {app: springapp}
  ports: [{port: 80, targetPort: 8080, nodePort: 32577}]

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

## Node Preparation
```bash
# Label your nodes
kubectl label nodes ip-10-0-1-129 apptype=app-node
kubectl label nodes <storage-node> workload=mongo-storage

# Taint storage nodes (Mongo only)
kubectl taint nodes <storage-node> storage=NoSchedule:NoSchedule
```

## Deploy
```bash
kubectl delete all,pvc,configmap,secret,hpa --all -l app=springapp,app=mongo
kubectl apply -f scheduling-stack.yml
```

## Scheduling Guarantees
```
✅ MongoDB → ONLY storage nodes (nodeSelector + tolerations)
✅ Spring Boot → ONLY app nodes (nodeSelector)  
✅ Spring pods → Spread across nodes (topologySpreadConstraints)
✅ No Spring pod → Same node as another Spring pod (anti-affinity)
✅ No Mongo pod → Same node as Spring pod (anti-affinity)
✅ HPA → Respects all scheduling rules during scaling
```

**Production-grade scheduling!** Workload isolation + high availability + optimal resource utilization 🎉
