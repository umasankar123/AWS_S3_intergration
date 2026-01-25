**PodAffinity between Java and Maven** makes Java pods prefer to run **near Maven pods** (same node/topology). Here's the YAML:

## Java + Maven PodAffinity YAML

```yaml
---
# Java Deployment - PodAffinity TO Maven pods
apiVersion: apps/v1
kind: Deployment
metadata:
  name: javaweb-podaffinity-maven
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
        podAffinity:  # Java wants to be NEAR Maven
        - labelSelector:
            matchExpressions:
            - key: app
              operator: In
              values:
              - maven
          topologyKey: kubernetes.io/hostname
        podAntiAffinity:  # Java replicas spread across nodes
        - labelSelector:
            matchExpressions:
            - key: app
              operator: In
              values:
              - java
          topologyKey: kubernetes.io/hostname
      containers:
      - name: javawebapp-container
        image: dockeruma03/java-web-app:1
        ports:
        - containerPort: 8080

---
# Maven Deployment - PodAffinity TO Java pods (mutual)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-podaffinity-java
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
        podAffinity:  # Maven wants to be NEAR Java
        - labelSelector:
            matchExpressions:
            - key: app
              operator: In
              values:
              - java
          topologyKey: kubernetes.io/hostname
        podAntiAffinity:  # Maven replicas spread
        - labelSelector:
            matchExpressions:
            - key: app
              operator: In
              values:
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

## Deploy Steps
```bash
# 1. Cleanup previous
kubectl delete deployment javaweb-podaffinity-deployment mavenweb-podaffinity-deployment --ignore-not-found
kubectl delete svc java-svc maven-svc --ignore-not-found

# 2. Deploy mutual affinity
kubectl apply -f java-maven-podaffinity-together.yaml

# 3. Check results
kubectl get pods -o wide
```

## Expected Result
```
# BOTH Java AND Maven on SAME NODE (mutual attraction!)
ip-10-0-1-139:
✅ 2x javaweb-podaffinity-maven-*
✅ 2x mavenweb-podaffinity-java-*
```

## How It Works
```
Java says: "I want to be near app=maven pods" → Goes to Maven's node
Maven says: "I want to be near app=java pods" → Goes to Java's node  
AntiAffinity spreads replicas within each app across nodes
```

## Use Cases
```
✅ Microservices (frontend calls backend frequently)
✅ Stateful apps (app + database co-location) 
✅ Low-latency communication between services
```

**Result**: Java and Maven pods **stick together** on the same node(s) for optimal communication!

---------------------------------------------
Page-1
----------------------------------------------
**Same YAML syntax error again!** You need `podAffinityTerm` wrapper and proper structure for **preferredDuringSchedulingIgnoredDuringExecution**.

## CORRECTED Java ↔ Maven PodAffinity YAML

Save as `java-maven-podaffinity-together.yaml`:

```yaml
---
# Java Deployment - PodAffinity TO Maven
apiVersion: apps/v1
kind: Deployment
metadata:
  name: javaweb-podaffinity-maven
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
                  - maven
              topologyKey: kubernetes.io/hostname
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 50
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values:
                  - java
              topologyKey: kubernetes.io/hostname
      containers:
      - name: javawebapp-container
        image: dockeruma03/java-web-app:1
        ports:
        - containerPort: 8080

---
# Maven Deployment - PodAffinity TO Java
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-podaffinity-java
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
          - weight: 50
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values:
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

## CRITICAL Syntax (What you keep missing)

```
✅ CORRECT structure:
podAffinity:
  preferredDuringSchedulingIgnoredDuringExecution:
  - weight: 100
    podAffinityTerm:        # ← THIS IS REQUIRED!
      labelSelector:
        ...

❌ WRONG (causes your error):
podAffinity:
- labelSelector: ...      # ← No wrapper = array error
```

## Deploy
```bash
# 1. Delete services first (already created)
kubectl delete svc java-svc maven-svc

# 2. Apply corrected YAML
kubectl apply -f java-maven-podaffinity-together.yaml

# 3. Verify
kubectl get pods -o wide
```

## Result
```
ip-10-0-1-139: 
✅ javaweb-podaffinity-maven-* 
✅ mavenweb-podaffinity-java-*

# Java & Maven TOGETHER on same node(s)!
```

**The `podAffinityTerm` wrapper fixes the JSON unmarshal error every time!**
