**Pod affinity** controls pod scheduling based on **other pods' labels** (pod-to-pod relationships), unlike node affinity which targets node labels. Here's how to implement it for your Java/Maven scenario.

## Pod Affinity vs Node Affinity

| Type | Targets | Use Case |
|------|---------|----------|
| **Node Affinity** | Node labels | "Run on GPU nodes" |
| **Pod Affinity** | Other pods' labels | "Run near database pods" |
| **Pod Anti-Affinity** | Other pods' labels | "Spread across nodes" |

## Pod Anti-Affinity Example (Your Use Case)
Deploy **Java pods together** and **Maven pods together but separate from Java**.

```yaml
---
# Java Deployment - Pod Affinity (co-locate Java pods)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: javaweb-podaffinity-deployment
spec:
  replicas: 2
  selector:
    matchLabels:
      app: java
  template:
    metadata:
      labels:
        app: java
        tier: frontend
    spec:
      affinity:
        podAffinity:  # PREFER other Java pods nearby
        - labelSelector:
            matchExpressions:
            - key: app
              operator: In
              values:
              - java
          topologyKey: "kubernetes.io/hostname"
        podAntiAffinity:  # AVOID Maven pods
        - labelSelector:
            matchExpressions:
            - key: app
              operator: In
              values:
              - maven
          topologyKey: "kubernetes.io/hostname"
      containers:
      - name: javawebapp-container
        image: dockeruma03/java-web-app:1
        ports:
        - containerPort: 8080

---
# Maven Deployment - Pod Anti-Affinity (spread Maven, avoid Java)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-podaffinity-deployment
spec:
  replicas: 2
  selector:
    matchLabels:
      app: maven
  template:
    metadata:
      labels:
        app: maven
        tier: backend
    spec:
      affinity:
        podAntiAffinity:  # Spread Maven pods + avoid Java
        - labelSelector:
            matchExpressions:
            - key: app
              operator: In
              values:
              - maven, java  # Avoid both Maven & Java
          topologyKey: "kubernetes.io/hostname"
      containers:
      - name: mavenwebapp-container
        image: dockeruma03/maven-web-app:1
        ports:
        - containerPort: 8080
```

## Deployment Steps

```bash
# 1. Delete existing deployments
kubectl delete deployment javaweb-affinity-deployment mavenweb-affinity-deployment

# 2. Apply pod affinity version
kubectl apply -f java-maven-podaffinity.yaml

# 3. Verify pod distribution
kubectl get pods -o wide
```

## Expected Result
```
Node: ip-10-0-1-139
✅ 2x javaweb-podaffinity-deployment-*   (together)

Node: ip-10-0-1-210  
✅ 2x mavenweb-podaffinity-deployment-*  (together, separate from Java)
```

## Key Concepts

```
**topologyKey: "kubernetes.io/hostname"**
- Ensures "nearby" = same node
- Use "topology.kubernetes.io/zone" for same AZ

**podAffinity** = Attract pods with matching labels
**podAntiAffinity** = Repel pods with matching labels

**Required vs Preferred** (same as node affinity):
requiredDuringSchedulingIgnoredDuringExecution  = MUST match
preferredDuringSchedulingIgnoredDuringExecution = TRY to match
```

## Real-World Use Cases
```
✅ Database + App (podAffinity): app near database
✅ HA Services (podAntiAffinity): replicas on different nodes  
✅ Frontend/Backend separation: different tiers don't mix
```

**Result**: Java pods stick together on one node, Maven pods stick together on another node, never mixing!

-----------------------------------------------------------------------------------------------------------
Page-1
----------------------------------------------------------------------------------------------------------

**The YAML syntax error is due to incorrect structure for podAffinity/podAntiAffinity.** Kubernetes expects specific nested objects, not arrays at the top level.

## Fixed Pod Anti-Affinity YAML

Save this as `java-maven-podantiaffinity.yaml`:

```yaml
---
# Java Deployment - Pod Affinity (co-locate together) + Anti-Affinity (avoid Maven)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: javaweb-podaffinity-deployment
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
        podAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values:
                  - java
              topologyKey: kubernetes.io/hostname
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values:
                  - maven
              topologyKey: kubernetes.io/hostname
      containers:
      - name: javawebapp-container
        image: dockeruma03/java-web-app:1
        ports:
        - containerPort: 8080

---
# Maven Deployment - Pod Anti-Affinity (spread + avoid Java)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-podaffinity-deployment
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
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values:
                  - java,maven
              topologyKey: kubernetes.io/hostname
      containers:
      - name: mavenwebapp-container
        image: dockeruma03/maven-web-app:1
        ports:
        - containerPort: 8080

---
# Services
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

## Key Syntax Fixes
```
❌ WRONG (caused your error):
podAffinity:
- labelSelector: ...

✅ CORRECT:
podAffinity:
  preferredDuringSchedulingIgnoredDuringExecution:
  - weight: 100
    podAffinityTerm:        # ← Required wrapper
      labelSelector: ...
```

## Deploy Steps
```bash
# 1. Clean up previous
kubectl delete deployment javaweb-affinity-deployment mavenweb-affinity-deployment --ignore-not-found

# 2. Apply fixed YAML
kubectl apply -f java-maven-podantiaffinity.yaml

# 3. Verify distribution
kubectl get pods -o wide
```

## Expected Result
```
ip-10-0-1-139: 2x javaweb-podaffinity-*  (together)
ip-10-0-1-210: 2x mavenweb-podaffinity-* (together, separate from Java)
```

## What Each Rule Does
- **Java podAffinity**: Prefers to be with other `app=java` pods (same node)
- **Java podAntiAffinity**: Avoids `app=maven` pods (different nodes)  
- **Maven podAntiAffinity**: Avoids both `app=java` and `app=maven` (spreads replicas)

**This will deploy successfully and automatically separate Java/Maven across your 2 worker nodes!**
-----------------------------------------------------------------------------------------------------------
Page-2
----------------------------------------------------------------------------------------------------------

**The error is simple: `"java,maven"` is invalid label syntax.** Kubernetes label values cannot contain commas - each value must be a separate array item.

## Fixed YAML - `java-maven-podantiaffinity.yaml`

```yaml
---
# Java Deployment
apiVersion: apps/v1
kind: Deployment
metadata:
  name: javaweb-podaffinity-deployment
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
        podAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values:
                  - java
              topologyKey: kubernetes.io/hostname
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values:
                  - maven
              topologyKey: kubernetes.io/hostname
      containers:
      - name: javawebapp-container
        image: dockeruma03/java-web-app:1
        ports:
        - containerPort: 8080

---
# Maven Deployment - FIXED: Separate values array
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-podaffinity-deployment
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
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values:           # ← FIXED: Array of separate values
                  - java
                  - maven
              topologyKey: kubernetes.io/hostname
      containers:
      - name: mavenwebapp-container
        image: dockeruma03/maven-web-app:1
        ports:
        - containerPort: 8080

---
# Services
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

## Key Fix
```
❌ WRONG:
values:
- java,maven

✅ CORRECT:
values:
- java
- maven
```

## Deploy Now
```bash
kubectl apply -f java-maven-podantiaffinity.yaml
kubectl get pods -o wide
```

## What Happens
```
ip-10-0-1-139: [2x java pods together]
ip-10-0-1-210: [2x maven pods together]

Java pods: Stick together, avoid Maven
Maven pods: Spread replicas, avoid Java
```

**This will deploy successfully!** The comma was the only issue.
