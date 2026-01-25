To deploy your Java web apps with node-specific scheduling on Kubernetes worker nodes "Java-worker1" and "Java-worker2", you'll create two deployments using node selectors and corresponding NodePort services. Here's the step-by-step process:

## Step 1: Label Your Worker Nodes
First, label your nodes so Kubernetes can target them specifically.

```bash
kubectl label nodes Java-worker1 app=java
kubectl label nodes Java-worker2 app=maven
```

Verify labels:
```bash
kubectl get nodes --show-labels
```

## Step 2: Create Complete YAML Manifests
Save this as `java-maven-deployments.yaml`:

```yaml
---
# Deployment 1: Java Web App on Java-worker1
apiVersion: apps/v1
kind: Deployment
metadata:
  name: javaweb-deployment
spec:
  replicas: 2
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 1
  minReadySeconds: 60
  selector:
    matchLabels:
      app: java
  template:
    metadata:
      labels:
        app: java
    spec:
      nodeSelector:
        app: java
      containers:
      - name: javawebapp-container
        image: dockeruma03/java-web-app:1
        ports:
        - containerPort: 8080
        resources:
          requests:
            memory: "256Mi"
            cpu: "250m"
          limits:
            memory: "512Mi"
            cpu: "500m"

---
# Service 1: Java Web App Service
apiVersion: v1
kind: Service
metadata:
  name: java-svc
spec:
  type: NodePort
  selector:
    app: java
  ports:
  - port: 80
    targetPort: 8080
    nodePort: 32767

---
# Deployment 2: Maven Web App on Java-worker2
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-deployment
spec:
  replicas: 2
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 1
  minReadySeconds: 60
  selector:
    matchLabels:
      app: maven
  template:
    metadata:
      labels:
        app: maven
    spec:
      nodeSelector:
        app: maven
      containers:
      - name: mavenwebapp-container
        image: dockeruma03/maven-web-app:1
        ports:
        - containerPort: 8080
        resources:
          requests:
            memory: "256Mi"
            cpu: "250m"
          limits:
            memory: "512Mi"
            cpu: "500m"

---
# Service 2: Maven Web App Service
apiVersion: v1
kind: Service
metadata:
  name: maven-svc
spec:
  type: NodePort
  selector:
    app: maven
  ports:
  - port: 80
    targetPort: 8080
    nodePort: 32768
```

## Step 3: Deploy the Applications
```bash
kubectl apply -f java-maven-deployments.yaml
```

## Step 4: Verify Deployment and Node Placement
Check deployments and node assignment:
```bash
# See pods and their nodes
kubectl get pods -o wide

# Check deployment status
kubectl get deployments

# Verify services
kubectl get svc
```

Expected output should show:
- `javaweb-deployment` pods on `Java-worker1`
- `mavenweb-deployment` pods on `Java-worker2`

## Step 5: Access Your Applications
Access via NodePort (replace `<node-ip>` with actual worker node IP):
```
Java app: http://<Java-worker1-ip>:32767
Maven app: http://<Java-worker2-ip>:32768
```

## Key Changes Made
1. **nodeSelector**: Added `nodeSelector` in both pod specs to target specific nodes
2. **Unique labels**: `app: java` for first deployment, `app: maven` for second
3. **Different services**: `java-svc` (port 32767) and `maven-svc` (port 32768)
4. **Resource limits**: Added to prevent resource contention
5. **Unique names**: All resources have distinct names

## Troubleshooting
If pods are pending, check:
```bash
kubectl describe pod <pod-name>
kubectl get nodes -l app=java
kubectl get nodes -l app=maven
```

The nodeSelector ensures Java app runs only on Java-worker1 and Maven app only on Java-worker2.

-----------------------------------------------------------------------------------------------
Page-1
-----------------------------------------------------------------------------------------------

Your pods are stuck in **Pending** state because of a **label key mismatch**. Here's the exact issue and fix:

## Root Cause
```
❌ WRONG - Your YAML nodeSelector:
nodeSelector:
  app: java          # Looking for "app" label
  app: maven         # Looking for "app" label

✅ CORRECT - Your actual node labels:
ip-10-0-1-139: name=Java-worker1
ip-10-0-1-210: name=Java-worker2
```
**Your deployments expect `app=java`/`app=maven` labels, but nodes have `name=Java-worker1`/`name=Java-worker2`.**

## Quick Fix - Option 1: Update Node Labels (Recommended)
```bash
# Remove wrong labels
kubectl label nodes ip-10-0-1-139 name-
kubectl label nodes ip-10-0-1-210 name-

# Add correct labels that match your YAML
kubectl label nodes ip-10-0-1-139 app=java
kubectl label nodes ip-10-0-1-210 app=maven

# Verify
kubectl get nodes --show-labels
```

## Quick Fix - Option 2: Update YAML to Match Node Labels
Replace your `java-maven-deployments.yaml` nodeSelector sections:

```yaml
# For Java deployment (ip-10-0-1-139)
spec:
  nodeSelector:
    name: Java-worker1     # ← Changed from "app: java"

# For Maven deployment (ip-10-0-1-210)  
spec:
  nodeSelector:
    name: Java-worker2     # ← Changed from "app: maven"
```

## Complete Steps to Fix

```bash
# 1. Clean up current deployments
kubectl delete -f java-maven-deployments.yaml

# 2. Option 1: Fix node labels (PREFERRED)
kubectl label nodes ip-10-0-1-139 app=java --overwrite
kubectl label nodes ip-10-0-1-210 app=maven --overwrite

# 3. Re-deploy
kubectl apply -f java-maven-deployments.yaml

# 4. Verify
kubectl get pods -o wide
```

## Expected Result
```
NAME                                       READY   STATUS    NODE
javaweb-deployment-xxx                     1/1     Running   ip-10-0-1-139
mavenweb-deployment-xxx                    1/1     Running   ip-10-0-1-210
```

## Additional Issue: Control Plane Taint
The error also mentions control-plane taint. Your worker nodes are fine, but if you want to deploy on control-plane too, add this toleration to both deployments:

```yaml
spec:
  template:
    spec:
      tolerations:
      - key: "node-role.kubernetes.io/control-plane"
        operator: "Exists"
        effect: "NoSchedule"
```

**Do Option 1 first (fix node labels) - that will solve 100% of your current issue!**


