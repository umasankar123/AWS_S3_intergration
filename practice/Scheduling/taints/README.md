**Taints** repel pods from nodes unless pods have matching **tolerations**. Perfect for your Java-worker1/Java-worker2 scenario!

## Taints vs Tolerations

| Taint (Node) | Toleration (Pod) | Result |
|--------------|------------------|--------|
| `key=value:NoSchedule` | Matches | Pod **CAN** schedule |
| `key=value:NoSchedule` | No match | Pod **REPELLED** |
| `:NoExecute` | Matches | Pod **stays running** |

## Step-by-Step Taint-Based Scheduling

### 1. Add Taints to Worker Nodes
```bash
# Taint Java-worker1 for Java apps only
kubectl taint nodes ip-10-0-1-139 app=java:NoSchedule

# Taint Java-worker2 for Maven apps only  
kubectl taint nodes ip-10-0-1-210 app=maven:NoSchedule

# Verify taints
kubectl describe nodes ip-10-0-1-139 | grep Taints
kubectl describe nodes ip-10-0-1-210 | grep Taints
```

### 2. Create Deployments with Tolerations
Save as `java-maven-taints.yaml`:

```yaml
---
# Java Deployment - Tolerates ONLY java taint
apiVersion: apps/v1
kind: Deployment
metadata:
  name: javaweb-taint-deployment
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
      tolerations:
      - key: "app"
        operator: "Equal"
        value: "java"
        effect: "NoSchedule"
      containers:
      - name: javawebapp-container
        image: dockeruma03/java-web-app:1
        ports:
        - containerPort: 8080

---
# Maven Deployment - Tolerates ONLY maven taint
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-taint-deployment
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
      tolerations:
      - key: "app"
        operator: "Equal"
        value: "maven"
        effect: "NoSchedule"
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

### 3. Deploy
```bash
# Cleanup previous
kubectl delete deployment,service -l app in (java,maven) --ignore-not-found

# Deploy taint-based
kubectl apply -f java-maven-taints.yaml

# Verify perfect node separation
kubectl get pods -o wide
```

## Expected Result
```
ip-10-0-1-139 (taint: app=java): 2x javaweb-taint-deployment-*
ip-10-0-1-210 (taint: app=maven): 2x mavenweb-taint-deployment-*
```

## Taint Effects Explained
```
NoSchedule     = Block new pods
NoExecute      = Kill running pods (with toleration grace period)
PreferNoSchedule = Soft repulsion
```

## Remove Taints (Cleanup)
```bash
kubectl taint nodes ip-10-0-1-139 app=java:NoSchedule-
kubectl taint nodes ip-10-0-1-210 app=maven:NoSchedule-
```

## Real-World Use Cases
```
✅ Dedicated nodes per team
✅ GPU/SSD node reservation  
✅ Master-only scheduling
✅ Spot instance handling
```

**Taints = strongest pod repulsion! Java stays on worker1, Maven stays on worker2 - guaranteed!**
----------------------------------------------------------------------------------------------------
Page-2
----------------------------------------------------------------------------------------------------

**Taints** in Kubernetes are **node‑level properties** that tell the scheduler:  
“Do **not** schedule certain pods on this node, unless those pods explicitly tolerate the taint.”  

Taints are the **opposite of node affinity**:  
- **Node affinity** = “attract” pods to nodes.  
- **Taints** = “repel” pods from nodes.  

***

## Basic structure of a taint

A taint has three parts:  
`key=value:Effect`  
Example:  
```bash
kubectl taint nodes ip-10-0-1-139 dedicated=java:NoSchedule
```

### Common effects

| Effect          | Meaning |
|-----------------|---------|
| `NoSchedule`    | New pods **cannot** be scheduled here unless they tolerate it. Existing pods are not evicted. |
| `PreferNoSchedule` | Scheduler **tries to avoid** this node but can still place pods there. |
| `NoExecute`     | Existing pods **without** this toleration are evicted; new pods are blocked. |

***

## Example: dedicate nodes with taints

You have:
- `ip-10-0-1-139` → Java‑only node  
- `ip-10-0-1-210` → Maven‑only node  

Apply taints:

```bash
kubectl taint nodes ip-10-0-1-139 dedicated=java:NoSchedule
kubectl taint nodes ip-10-0-1-210 dedicated=maven:NoSchedule
```

Then add **tolerations** to the matching deployments:

### Java deployment (tolerates Java‑node taint)

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: javaweb-tainted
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
      tolerations:
      - key: "dedicated"
        operator: "Equal"
        value: "java"
        effect: "NoSchedule"
      containers:
      - name: javawebapp-container
        image: dockeruma03/java-web-app:1
        ports:
        - containerPort: 8080
```

### Maven deployment (tolerates Maven‑node taint)

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mavenweb-tainted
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
      tolerations:
      - key: "dedicated"
        operator: "Equal"
        value: "maven"
        effect: "NoSchedule"
      containers:
      - name: mavenwebapp-container
        image: dockeruma03/maven-web-app:1
        ports:
        - containerPort: 8080
```

Apply:
```bash
kubectl apply -f java-maven-tainted.yaml
```

Result:
- Only Java‑tolerated pods → `ip-10-0-1-139`.  
- Only Maven‑tolerated pods → `ip-10-0-1-210`.  

***

## Other common taint use cases

- **GPU / special‑hardware nodes**:  
  `nvidia.com/gpu=true:NoSchedule` → only GPU‑aware pods can land there.  
- **Control‑plane protection**:  
  Kubernetes auto‑taints control‑plane nodes so regular workloads avoid them.  
- **Maintenance / drain**:  
  Add `node.kubernetes.io/unschedulable:NoSchedule` or `NoExecute` to drain a node safely.

If you tell me what you want to **achieve** (e.g., “only Java on worker1, only Maven on worker2”), I can give you a concrete taint + toleration setup for your cluster.

----------------------------------------------------------------------------------------------------
Page-3
----------------------------------------------------------------------------------------------------


Yes, you **can** deploy an Nginx pod on the **master** node using a **toleration**, but you must match the master’s taints.

### 1. Check the master node taint

```bash
kubectl describe node ip-10-0-1-120 | grep Taints
```

Typical output for a control‑plane node:

```text
Taints:             node-role.kubernetes.io/control-plane:NoSchedule
```

This taint prevents normal workloads from landing on the master.

***

### 2. Create an Nginx deployment that tolerates the master

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-on-master
spec:
  replicas: 1
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      tolerations:
      - key: "node-role.kubernetes.io/control-plane"
        operator: "Exists"
        effect: "NoSchedule"
      containers:
      - name: nginx
        image: nginx:1.25
        ports:
        - containerPort: 80
```

Apply it:

```bash
kubectl apply -f nginx-on-master.yaml
```

### 3. Verify it lands on master

```bash
kubectl get pods -o wide
```

You should see:

```text
nginx-on-master-xxxxx   1/1     Running   ip-10-0-1-120
```

***

### Notes / Best practices

- **Not recommended for production**:  
  Master nodes are meant for control‑plane components. Running application pods there can affect cluster stability.
- **Use for testing only** or for special system components (like ingress controllers) that are designed to run on masters.
- If you want **only** Nginx on master and nothing else, you can add a **nodeSelector** as well:

  ```yaml
  spec:
    template:
      spec:
        nodeSelector:
          node-role.kubernetes.io/control-plane: ""
        tolerations:
        - key: "node-role.kubernetes.io/control-plane"
          operator: "Exists"
          effect: "NoSchedule"
  ```

If you tell me your exact master taint (from `kubectl describe node <master>`), I can give you the precise toleration line for your cluster.
