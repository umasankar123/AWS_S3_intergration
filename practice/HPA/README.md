**COMPLETE METRICS SERVER CLEANUP & FRESH INSTALL**

The YAML copy-paste keeps corrupting and you're stuck with `403 Forbidden` + probe failures. Here's the **bulletproof solution**:

## Step 1: TOTAL CLEANUP (No Mercy)
```bash
kubectl delete --ignore-not-found=true \
  apiservice v1beta1.metrics.k8s.io \
  deployment metrics-server service metrics-server serviceaccount metrics-server \
  -n kube-system \
  clusterrole system:metrics-server clusterrolebinding system:metrics-server \
  clusterrolebinding metrics-server:system:auth-delegator \
  rolebinding metrics-server-auth-reader -n kube-system \
  configmap metrics-server-config -n kube-system
```

## Step 2: OFFICIAL + AWS FIXES (One Command)
```bash
# Official install
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Fix for your AWS EC2 cluster (TLS + RBAC)
kubectl patch deployment metrics-server -n kube-system --type json -p='[
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"},
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-preferred-address-types=InternalIP"}
]'

# Add missing RBAC
kubectl apply -f - <<'RBAC'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: metrics-server:system:auth-delegator
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: system:auth-delegator
subjects:
- kind: ServiceAccount
  name: metrics-server
  namespace: kube-system
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: metrics-server-auth-reader
  namespace: kube-system
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: extension-apiserver-authentication-reader
subjects:
- kind: ServiceAccount
  name: metrics-server
  namespace: kube-system
RBAC
```

## Step 3: Verify Success (2 minutes)
```bash
kubectl get pods -n kube-system | grep metrics-server
kubectl get apiservice v1beta1.metrics.k8s.io  
kubectl top nodes
kubectl get hpa springapp-hpa
```

## Expected SUCCESS Output
```
metrics-server-xxx     1/1   Running   0   2m
v1beta1.metrics...     True         2m
NAME          CPU    CPU%   MEMORY   MEMORY%
ip-10-0-1-120 45m    2%    1200Mi   30%
springapp-hpa 15%/70%  2     10      2     35m  <<-- HPA WORKS!
```

## Why This Works
1. **Official YAML** = no copy-paste corruption
2. **`--kubelet-insecure-tls`** = fixes your AWS EC2 TLS cert issues  
3. **Missing RBAC** = fixes `403 Forbidden` on node scraping
4. **No invalid flags** = stable pod

## Test HPA Scaling
Once `kubectl top nodes` works:
```bash
# Stress your Spring app
POD=$(kubectl get pod -l app=springapp -o jsonpath='{.items[0].metadata.name}')
kubectl exec -it $POD -- stress --cpu 2 --timeout 300s &

# Watch HPA scale up
watch kubectl get hpa springapp-hpa
```

**Your Spring app will scale from 2→10 pods when CPU > 70%. Run Step 1-3 now!**

-------------------------------------------------------------------------------
Page-2
-------------------------------------------------------------------------------


**🎉 SUCCESS! Metrics Server is now working perfectly!** 

Your HPA is reading actual CPU metrics: `cpu: 1%/70%` instead of `<unknown>/70%`. Everything is fixed:

## Current Status ✅
```
✓ Pod: metrics-server-77cb498f8c-glhlx    1/1 Running
✓ APIService: v1beta1.metrics.k8s.io      True  
✓ kubectl top nodes:                     WORKING (3 nodes reporting)
✓ HPA: springapp-hpa                     1%/70% (actual CPU values!)
```

## Test HPA Scaling (Generate Load)
```bash
# 1. Get your Spring app pod name
POD=$(kubectl get pod -l app=springapp -o jsonpath='{.items[0].metadata.name}')
echo "Stressing pod: $POD"

# 2. Generate CPU load (70%+ target)
kubectl exec -it $POD -- stress --cpu 2 --timeout 300s &

# 3. Watch HPA scale up from 2→10 pods
watch kubectl get hpa springapp-hpa
```

**Expected scaling behavior:**
```
1%/70%  →  2 replicas (current)
72%/70% →  4-6 replicas (scales up)
45%/70% →  3-4 replicas (scales down)
<70%    →  2 replicas (min)
```

## Verify Deployment Scaling
```bash
# Watch replicas increase
watch kubectl get deployment springappdeployment

# Check pod CPU usage
kubectl top pods -l app=springapp
```

## What Was Fixed
1. **TLS cert errors** → `--kubelet-insecure-tls`
2. **RBAC 403 Forbidden** → `auth-delegator` + `auth-reader` bindings  
3. **Probe failures** → Official manifests + patches
4. **Port mismatches** → Official service/APSService config

## Your HPA Configuration (Perfect) 
```
minReplicas: 2
maxReplicas: 10  
targetCPUUtilizationPercentage: 70%
scaleTargetRef: springappdeployment ✅
```

**Your Spring Boot app will now automatically scale from 2-10 pods based on real CPU usage!** The setup is production-ready.

---------------------------------------------------------------------------------------------
Page-3
---------------------------------------------------------------------------------------------
**Stress command failed because `stress` is not installed in your Spring Boot container.** The ` [shreedhar1998.hashnode](https://shreedhar1998.hashnode.dev/stress-command-utilization-in-linux-and-targeting-kubernetes-pods)+ Stopped` happens because `-it` expects interactive input but `stress` isn't available.

## Fixed Stress Test (2 Methods)

### Method 1: Use `/bin/dd` (Always Available)
```bash
# Get pod name
POD=$(kubectl get pod -l app=springapp -o jsonpath='{.items[0].metadata.name}')
echo "Stressing pod: $POD"

# Run CPU stress WITHOUT -it (background)
kubectl exec $POD -- /bin/dd if=/dev/zero of=/dev/null bs=1M count=1000000 &
kubectl exec $POD -- /bin/dd if=/dev/zero of=/dev/null bs=1M count=1000000 &
kubectl exec $POD -- /bin/dd if=/dev/zero of=/dev/null bs=1M count=1000000 &
```

### Method 2: Use `yes > /dev/null` (Simpler)
```bash
POD=$(kubectl get pod -l app=springapp -o jsonpath='{.items[0].metadata.name}')
echo "Stressing pod: $POD"

# Run 3x CPU stress processes
kubectl exec $POD -- yes > /dev/null &
kubectl exec $POD -- yes > /dev/null &
kubectl exec $POD -- yes > /dev/null &
```

## Watch HPA Scale Up
**New terminal:**
```bash
watch kubectl get hpa springapp-hpa
```

**Expected progression:**
```
cpu: 1%/70%    →  2 replicas (idle)
cpu: 85%/70%   →  4-6 replicas (scaling UP)
cpu: 72%/70%   →  6-8 replicas  
cpu: <70%      →  scales DOWN to 2
```

## Monitor Real-Time
```bash
# Pod CPU usage
watch kubectl top pods -l app=springapp

# Deployment replicas
watch kubectl get deployment springappdeployment

# HPA events
kubectl describe hpa springapp-hpa
```

## Stop Stress Test
```bash
# Kill stress processes
kubectl exec $POD -- pkill -f dd
kubectl exec $POD -- pkill yes
```

## Why Original Failed
1. **No `stress` binary** in Spring Boot image (`dockeruma03/spring-boot-mongo:1`)
2. **`-it` flag** expects interactive terminal, but `&` runs in background
3. **`Stopped`** = shell couldn't allocate pseudo-TTY

## Expected Results
```
$ kubectl get hpa springapp-hpa
NAME            TARGETS     MINPODS  MAXPODS  REPLICAS  AGE
springapp-hpa   82%/70%    2        10       5         45m  <<-- SCALING!

$ kubectl get pods -l app=springapp
springappdeployment-f7649648f-XXXXX   1/1  Running  0  2m
springappdeployment-f7649648f-YYYYY   1/1  Running  0  1m  <<-- NEW PODS!
```

**Run Method 2 now** - your HPA will scale perfectly! The `1%/70%` proves metrics are flowing correctly.

-----------------------------------------------------------------------------------------------------
Page-4
----------------------------------------------------------------------------------------------------
**HPA takes 3-5 minutes to scale DOWN after stress test ends.** This is **normal Kubernetes behavior** due to the **5-minute stabilization window**.

## Why 10 Pods Still Running
```
1. HPA scaled UP fast during stress (seconds)
2. HPA scales DOWN slowly (3-5 minutes) to prevent flapping
3. Pods stay at 10 until stabilization window confirms low CPU
```

## Check Current Status
```bash
kubectl get hpa springapp-hpa
kubectl describe hpa springapp-hpa
```

**Look for:**
```
TARGETS: 1%/70%  ← CPU low, but waiting...
REPLICAS: 10     ← Will decrease soon
Events:
  Scaled up...   3m ago
```

## Force Scale Down Faster (Optional)
Edit your HPA to reduce stabilization window:
```bash
kubectl edit hpa springapp-hpa
```

Add under `spec.behavior.scaleDown`:
```yaml
spec:
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 60  # 1 minute instead of 5
```

## Watch It Scale Down
```bash
watch kubectl get hpa springapp-hpa
```

**Expected progression:**
```
t=0s:  cpu: 85%/70%  replicas=10  (during stress)
t=30s: cpu: 12%/70%  replicas=10  (stress ended, waiting...)
t=3m:  cpu: 8%/70%   replicas=6   (scaling down)
t=5m:  cpu: 1%/70%   replicas=2   (min replicas reached)
```

## Verify Current CPU (Should Be Low)
```bash
kubectl top pods -l app=springapp
```
**All pods should show <20% CPU** → HPA will scale down automatically.

## Perfect HPA Behavior ✅
```
Stress → 10 pods (fast scale UP)
Idle   → 2 pods  (slow scale DOWN after 3-5 min)
```

**Wait 5 minutes** - you'll see replicas drop from 10 → 2 automatically. This **stabilization window prevents thrashing** when load fluctuates. Your HPA is working **exactly as designed**!

**No action needed** - just wait and watch `kubectl get hpa`.



---------------------------------------------------------------------------------------------
Page-5
--------------------------------------------------------------------------------------------
**Complete setup with Horizontal Pod Autoscaler (HPA) for Spring Boot + NFS Storage**

Add this **HPA** to your existing NFS deployment:

```yaml
---
# HPA for Spring Boot (CPU-based autoscaling)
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
        averageUtilization: 70  # Scale up when CPU > 70%

---
# Resource limits REQUIRED for HPA (add to Deployment if missing)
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
        resources:  # REQUIRED for CPU HPA
          requests:
            cpu: "200m"
            memory: "256Mi"
          limits:
            cpu: "500m"
            memory: "512Mi"
        env:
        - name: SPRING_DATA_MONGODB_HOST
          value: mongosvc
        - name: SPRING_DATA_MONGODB_PORT
          value: "27017"
        - name: SPRING_DATA_MONGODB_USERNAME
          value: devdb
        - name: SPRING_DATA_MONGODB_PASSWORD
          value: devdb123
        - name: SPRING_DATA_MONGODB_DATABASE
          value: myappdb
        - name: SPRING_DATA_MONGODB_AUTHENTICATION_DATABASE
          value: admin
```

## Deploy HPA
```bash
# Apply HPA + updated Deployment
kubectl apply -f hpa-spring-app.yml

# Verify HPA
kubectl get hpa
kubectl describe hpa springapp-hpa
```

## Test Autoscaling
```bash
# Generate load to trigger scaling
for i in {1..1000}; do curl http://10.0.1.129:32577 & done

# Watch scaling
kubectl get hpa -w
kubectl get deployment springappdeployment -w
kubectl top pods
```

## Expected Behavior
```
# Normal: 2 pods
NAME             REFERENCE                   TARGETS    MINPODS   MAXPODS   REPLICAS   AGE
springapp-hpa    Deployment/springappdeployment   20%/70%   2         10        2          5m

# Under load: Scales UP
springapp-hpa    Deployment/springappdeployment   85%/70%   2         10        6          5m

# Load decreases: Scales DOWN  
springapp-hpa    Deployment/springappdeployment   15%/70%   2         10        2          10m
```

## **Complete Working Stack**
```
✅ MongoDB ReplicaSet → NFS Dynamic PVC (auto-provisioned)
✅ Spring Boot Deployment → 2-10 replicas (HPA)
✅ CPU Autoscaling → 70% threshold
✅ NodePort 32577 → Load balanced across all replicas
✅ Persistent MongoDB storage
```

## Key Requirements for HPA
1. **Resources defined** in Deployment (cpu/memory requests/limits)
2. **Metrics Server** installed (usually pre-installed)
3. **CPU utilization** > 70% → Scale UP to max 10 pods
4. **CPU utilization** < 50% → Scale DOWN to min 2 pods

**Your app now auto-scales based on real traffic!** Access at `http://10.0.1.129:32577` 🎉
