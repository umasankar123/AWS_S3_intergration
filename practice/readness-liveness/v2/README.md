**Complete Production Stack with ConfigMap + Secrets + HPA + NFS + Liveness/Readiness Probes**

## Updated Spring Boot Deployment with Probes (`production-stack.yml`)

```yaml
---
# ConfigMap & Secrets (same as before)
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
apiVersion: v1
kind: Secret
metadata:
  name: mongo-secret
type: Opaque
data:
  mongodb-username: ZGV2ZGI=      # devdb
  mongodb-password: ZGV2ZGIxMjM=  # devdb123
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
        livenessProbe:
          exec:
            command:
            - mongosh
            - --eval
            - db.adminCommand('ping')
          initialDelaySeconds: 30
          periodSeconds: 10
          timeoutSeconds: 5
          failureThreshold: 3
        readinessProbe:
          exec:
            command:
            - mongosh
            - --eval
            - db.adminCommand('ping')
          initialDelaySeconds: 10
          periodSeconds: 5
        resources:
          requests:
            cpu: "100m"
            memory: "256Mi"
          limits:
            cpu: "500m"
            memory: "512Mi"
      volumes:
      - name: mongo-storage
        persistentVolumeClaim:
          claimName: mongo-nfs-pvc

---
# Services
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
# Spring Boot Deployment with PRODUCTION PROBES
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
        # Spring Boot Actuator Probes (Spring Boot 2.3+)
        livenessProbe:
          httpGet:
            path: /actuator/health/liveness
            port: 8080
          initialDelaySeconds: 60
          periodSeconds: 10
          timeoutSeconds: 5
          failureThreshold: 3
        readinessProbe:
          httpGet:
            path: /actuator/health/readiness
            port: 8080
          initialDelaySeconds: 30
          periodSeconds: 5
          timeoutSeconds: 3
          successThreshold: 1
          failureThreshold: 3
        startupProbe:  # Prevents liveness killing slow starts
          httpGet:
            path: /actuator/health/liveness
            port: 8080
          initialDelaySeconds: 10
          periodSeconds: 5
          failureThreshold: 30  # ~2.5 minutes max startup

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

## Deploy Production Stack
```bash
kubectl delete all,pvc,configmap,secret,hpa --all -l app=springapp,app=mongo
kubectl apply -f production-stack.yml
kubectl get all,pvc,configmap,secret,hpa
```

## Probe Behavior
```
**Liveness Probe** (/actuator/health/liveness): 
✅ Checks app internal health (memory, threads)
❌ Fails → Pod RESTART

**Readiness Probe** (/actuator/health/readiness): 
✅ Checks MongoDB connectivity + app ready
❌ Fails → Remove from Service (no traffic)

**Startup Probe**: 
✅ Gives Spring Boot time to initialize (~2.5min max)
```

## Spring Boot Requirements
Your `dockeruma03/spring-boot-mongo:1` image needs **Spring Boot Actuator** with probes enabled:
```
# In application.properties (if not already present)
management.endpoint.health.probes.enabled=true
management.health.kubernetes.enabled=true
management.health.livenessstate.enabled=true
management.health.readinessstate.enabled=true
```

## Verify Probes Working
```bash
# Check pod conditions
kubectl describe pod -l app=springapp

# Test probes directly
kubectl exec deployment/springappdeployment -- curl localhost:8080/actuator/health/liveness
kubectl exec deployment/springappdeployment -- curl localhost:8080/actuator/health/readiness
```

**Production-ready stack complete!** ✅ Config/Secrets + HPA + NFS + Full probe suite 🎉
