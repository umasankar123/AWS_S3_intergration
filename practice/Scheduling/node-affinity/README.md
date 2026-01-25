Node affinity provides more flexible pod-to-node scheduling than nodeSelector. Here's how to convert your previous deployments to use **node affinity** instead.

## Node Affinity vs NodeSelector

| Feature | NodeSelector | Node Affinity |
|---------|-------------|---------------|
| **Matching** | Exact key-value match only | Multiple operators (In, NotIn, Gt, Lt, Exists) |
| **Flexibility** | Hard requirement only | **Required** (hard) + **Preferred** (soft) |
| **Logic** | All labels must match | OR/AND logic with multiple terms |
| **Use case** | Simple, small clusters | Complex rules, production |

## Updated YAML with Node Affinity

Replace your `java-maven-deployments.yaml` with this **node affinity** version:

```yaml
---
# Java Deployment - REQUIRED Node Affinity (ip-10-0-1-139)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: javaweb-affinity-deployment
spec:
  replicas: 2
  selector:
    matchLabels:
      app: java
  template:
    metadata:
      labels:
        app: java
    spec:
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:  # Hard requirement
            nodeSelectorTerms:
            - matchExpressions:
              - key: app
                operator: In
                values:
                - java
      containers:
      - name: javawebapp-container
        image: dockeruma03/java-web-app:1
        ports:
        - containerPort: 8080

---
# Maven Deployment - PREFERRED Node Affinity (ip-10-0-1-210)  
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-affinity-deployment
spec:
  replicas: 2
  selector:
    matchLabels:
      app: maven
  template:
    metadata:
      labels:
        app: maven
    spec:
      affinity:
        nodeAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:  # Soft preference
          - weight: 80  # Higher weight = stronger preference
            preference:
              matchExpressions:
              - key: app
                operator: In
                values:
                - maven
          requiredDuringSchedulingIgnoredDuringExecution:  # Still hard requirement
            nodeSelectorTerms:
            - matchExpressions:
              - key: app
                operator: Exists  # Node must have 'app' label
      containers:
      - name: mavenwebapp-container
        image: dockeruma03/maven-web-app:1
        ports:
        - containerPort: 8080

---
# Services (unchanged)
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
    nodePort: 32760
```

## Step-by-Step Deployment

```bash
# 1. Ensure correct node labels (from previous fix)
kubectl label nodes ip-10-0-1-139 app=java --overwrite
kubectl label nodes ip-10-0-1-210 app=maven --overwrite

# 2. Delete old deployments
kubectl delete deployment javaweb-deployment mavenweb-deployment

# 3. Apply node affinity deployments
kubectl apply -f java-maven-affinity.yaml

# 4. Verify node placement
kubectl get pods -o wide
```

## Node Affinity Types Explained

```
**Required** (Hard - like nodeSelector)
- Pod schedules ONLY if condition matches
- Fails scheduling if no match

**Preferred** (Soft - intelligent fallback)  
- Weight (1-100): Higher = stronger preference
- Pod schedules even if no match (uses other nodes)

**Operators Available:**
- In/NotIn: Multiple values
- Gt/Lt: Numeric comparison  
- Exists/DoesNotExist: Key presence only
```

## Verify Results
```bash
kubectl get pods -o wide -l app=java    # Should be on ip-10-0-1-139
kubectl get pods -o wide -l app=maven   # Should be on ip-10-0-1-210
```

**Result**: Java pods **must** run on `app=java` node, Maven pods **prefer** `app=maven` node but can fallback if needed.

--------------------------------------------------------------------------------------------------------------------------
Page-1
--------------------------------------------------------------------------------------------------------------------------

**Your Java pods are running perfectly on `ip-10-0-1-139` (Java-worker1), but Maven pods are stuck in Pending.** Here's the exact issue and fix:

## Root Cause Analysis
```
✅ Java works: nodeSelectorTerms → key: name → Java-worker1 ✓
❌ Maven fails: requiredDuringSchedulingIgnoredDuringExecution → key: name → Exists
```

**Problem**: Maven's `required` rule says "node must have `name` label" (which both nodes do), BUT the `preferredDuringSchedulingIgnoredDuringExecution` has **incorrect YAML indentation**. Kubernetes ignores malformed preferred rules, leaving only the `Exists` requirement which blocks scheduling.

**Error message confirms**: "2 node(s) didn't match Pod's node affinity/selector"

## Fixed Maven Deployment YAML

Replace your `java-maven-affinity.yaml` **Maven section only**:

```yaml
---
# Maven Deployment - FIXED Node Affinity (ip-10-0-1-210)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-affinity-deployment
spec:
  replicas: 2
  selector:
    matchLabels:
      app: maven
  template:
    metadata:
      labels:
        app: maven
    spec:
      affinity:
        nodeAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:  # FIXED: Proper indentation
          - weight: 80
            preference:
              matchExpressions:
              - key: name
                operator: In
                values:
                - Java-worker2
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
            - matchExpressions:
              - key: name
                operator: In
                values:
                - Java-worker2
      containers:
      - name: mavenwebapp-container
        image: dockeruma03/maven-web-app:1
        ports:
        - containerPort: 8080
```

## Quick Fix Steps

```bash
# 1. Delete broken deployment
kubectl delete deployment mavenweb-affinity-deployment

# 2. Update YAML file with fixed Maven section above

# 3. Re-apply
kubectl apply -f java-maven-affinity.yaml

# 4. Verify
kubectl get pods -o wide
```

## Expected Output
```
NAME                                       READY   STATUS    NODE
javaweb-affinity-deployment-xxx            1/1     Running   ip-10-0-1-139
mavenweb-affinity-deployment-xxx           1/1     Running   ip-10-0-1-210   ← Now works!
```

## Key Changes Made
1. **Fixed YAML indentation** in `preferredDuringSchedulingIgnoredDuringExecution`
2. **Changed Maven `required` rule** from `Exists` to exact `name: Java-worker2` match
3. **Both rules now align** - preferred + required target the same node

## Node Affinity Summary
```
Java: REQUIRED affinity → MUST run on Java-worker1 ✓
Maven: PREFERRED(80%) + REQUIRED → STRONGLY prefers Java-worker2 ✓
```

**Deploy the fix above and both apps will run on their target nodes!** [cast](https://cast.ai/blog/node-affinity-and-other-ways-to-control-scheduler/)
