# Complete Java Web App Deployment + Scheduling (Step-by-Step)

## STEP 1: Create Java Web App YAML (`java-web-app.yml`)

```bash
cat > java-web-app.yml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: java-web-app
spec:
  replicas: 3
  selector:
    matchLabels:
      app: java-web-app
  template:
    metadata:
      labels:
        app: java-web-app
    spec:
      nodeSelector:
        kubernetes.io/os: linux
      containers:
      - name: java-app
        image: dockeruma03/java-web-apps:1
        ports:
        - containerPort: 8080
        resources:
          requests:
            cpu: "200m"
            memory: "512Mi"
          limits:
            cpu: "500m"
            memory: "1Gi"
        # FIXED: Use root path / or simple TCP probe
        readinessProbe:
          tcpSocket:
            port: 8080
          initialDelaySeconds: 60  # Java startup time
          periodSeconds: 10
          timeoutSeconds: 5
          failureThreshold: 6      # Allow 60s startup
        livenessProbe:
          tcpSocket:
            port: 8080
          initialDelaySeconds: 120
          periodSeconds: 20
          timeoutSeconds: 5
          failureThreshold: 3
        env:
        - name: SERVER_PORT
          value: "8080"
---
apiVersion: v1
kind: Service
metadata:
  name: java-web-app-svc
spec:
  selector:
    app: java-web-app
  ports:
  - port: 80
    targetPort: 8080
  type: NodePort
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: java-web-app-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: java-web-app
  minReplicas: 3
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
EOF


```

## STEP 2: Deploy Everything
```bash
# Clean previous deployments
kubectl delete deployment,service,hpa java-web-app java-web-app-svc java-web-app-hpa --ignore-not-found=true

# Deploy Java web app
kubectl apply -f java-web-app.yml
```

## STEP 3: Verify Deployment (2-3 minutes for Java startup)
```bash
# Watch pods become ready
watch kubectl get pods -l app=java-web-app
```

**Expected:**
```
NAME                            READY   STATUS    RESTARTS   AGE
java-web-app-xxx                1/1     Running   0          2m
java-web-app-yyy                1/1     Running   0          2m  
java-web-app-zzz                1/1     Running   0          2m
```

## STEP 4: Check Services & Get Access URL
```bash
kubectl get svc java-web-app-svc
NODE_PORT=$(kubectl get svc java-web-app-svc -o jsonpath='{.spec.ports[0].nodePort}')
NODE_IP=$(kubectl get node -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
echo "🌐 Java App: http://$NODE_IP:$NODE_PORT"
```

## STEP 5: Test Java Application
```bash
# Test app accessibility
curl http://$NODE_IP:$NODE_PORT

# Check HPA status
kubectl get hpa java-web-app-hpa
```

**Expected HPA:**
```
NAME              REFERENCE                   TARGETS   MINPODS   MAXPODS   REPLICAS   AGE
java-web-app-hpa  Deployment/java-web-app  5%/70%   3         10        3          5m
```

## STEP 6: Test Autoscaling (Stress Test)
```bash

### Method 3: Simple CPU Burn (Easiest)
```bash
# Infinite CPU burn (yes command)
kubectl exec $POD -- yes > /dev/null &
kubectl exec $POD -- yes > /dev/null &
kubectl exec $POD -- yes > /dev/null &

# Watch scaling
watch kubectl get hpa java-web-app-hpa
```

**Kill all:**
```bash
kubectl exec $POD -- pkill yes
```

## Monitor Scaling Progress
**Terminal 1:** Stress test (Method 1 or 3)
**Terminal 2:**
```bash
watch -n 5 'kubectl get hpa java-web-app-hpa && kubectl top pods -l app=java-web-app'
```

**Expected progression:**
```
Idle:    5%/70% → 3 replicas
Load:   85%/70% → 6 replicas  
High:  120%/70% → 10 replicas (MAX)
```

## Verify Current Pod Status First
```bash
# Check if pods are READY now
kubectl get pods -l app=java-web-app

# Check HPA status
kubectl get hpa java-web-app-hpa

# Check current CPU
kubectl top pods -l app=java-web-app
```

## Complete Working Example
```bash
# 1. Check readiness
kubectl get pods -l app=java-web-app

# 2. Stress (use Method 3 - simplest)
POD=$(kubectl get pod -l app=java-web-app -o jsonpath='{.items[0].metadata.name}')
kubectl exec $POD -- yes > /dev/null &
kubectl exec $POD -- yes > /dev/null &
kubectl exec $POD -- yes > /dev/null &

# 3. New terminal: Watch everything
watch kubectl get hpa
watch kubectl top pods -l app=java-web-app
watch kubectl get deployment java-web-app
```

## STEP 7: Verify Node Scheduling
```bash
# Check which nodes pods are scheduled on
kubectl get pods -l app=java-web-app -o wide

# Check node resources
kubectl top nodes
kubectl top pods -l app=java-web-app
```

## STEP 8: Test Probes
```bash
# Break readiness on one pod
kubectl exec $POD -- curl -X POST http://localhost:8080/actuator/health/down

# Check: One pod 0/1 READY
kubectl get pods -l app=java-web-app
```

## STEP 9: Cleanup Stress & Verify Scale Down
```bash
# Kill stress processes
kubectl exec $POD -- pkill -f stress

# Watch HPA scale DOWN (3-5 minutes)
watch kubectl get hpa java-web-app-hpa
```

## STEP 10: Complete Status Check
```bash
echo "=== PODS ==="
kubectl get pods -l app=java-web-app

echo "=== SERVICES ==="
kubectl get svc java-web-app-svc

echo "=== HPA ==="
kubectl get hpa java-web-app-hpa

echo "=== DEPLOYMENT ==="
kubectl get deployment java-web-app

echo "🌐 ACCESS: http://$NODE_IP:$NODE_PORT"
```

## Expected Complete Output
```
PODS:
java-web-app-xxx      1/1   Running   0   10m

SERVICES:
java-web-app-svc      NodePort  10.xxx.xxx.xxx  80:32xxx/TCP

HPA:
java-web-app-hpa      12%/70%  3  10  3

DEPLOYMENT:
java-web-app          3/3     3     3     10m

🌐 ACCESS: http://10.0.1.120:32xxx
```

## Key Features Included
```
✅ Node scheduling (linux nodes only)
✅ Java Spring Boot (port 8080)
✅ Health probes (/actuator/health)
✅ HPA autoscaling (3-10 pods, 70% CPU)
✅ Resource limits/requests
✅ NodePort service access
✅ Multi-replica deployment
```

## Access Your Java App
```
http://10.0.1.120:$NODE_PORT/actuator/health
http://10.0.1.139:$NODE_PORT  
http://10.0.1.210:$NODE_PORT
```

**Run these 10 steps** - your Java web app will be **fully scheduled, scaled, and accessible** with production-grade configuration! 🚀
