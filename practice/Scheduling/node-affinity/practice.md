ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ nano java-maven-affinity.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ cat java-maven-affinity.yaml 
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl apply -f java-maven-affinity.yaml
deployment.apps/javaweb-affinity-deployment created
deployment.apps/mavenweb-affinity-deployment created
service/java-svc created
service/maven-svc created
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                               READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-5bc8ccc575-h87cn   0/1     Pending   0          13s
pod/javaweb-affinity-deployment-5bc8ccc575-hxhjq   0/1     Pending   0          13s
pod/mavenweb-affinity-deployment-5f7bfbcd4-lvxds   0/1     Pending   0          13s
pod/mavenweb-affinity-deployment-5f7bfbcd4-qnwfc   0/1     Pending   0          13s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   13s
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        6m49s
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   13s

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    0/2     2            0           13s
deployment.apps/mavenweb-affinity-deployment   0/2     2            0           13s

NAME                                                     DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575   2         2         0       13s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4   2         2         0       13s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl describe pod javaweb-affinity-deployment-5bc8ccc575-h87cn
Name:             javaweb-affinity-deployment-5bc8ccc575-h87cn
Namespace:        default
Priority:         0
Service Account:  default
Node:             <none>
Labels:           app=java
                  pod-template-hash=5bc8ccc575
Annotations:      <none>
Status:           Pending
IP:               
IPs:              <none>
Controlled By:    ReplicaSet/javaweb-affinity-deployment-5bc8ccc575
Containers:
  javawebapp-container:
    Image:        dockeruma03/java-web-app:1
    Port:         8080/TCP
    Host Port:    0/TCP
    Environment:  <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-5nssx (ro)
Conditions:
  Type           Status
  PodScheduled   False 
Volumes:
  kube-api-access-5nssx:
    Type:                    Projected (a volume that contains injected data from multiple sources)
    TokenExpirationSeconds:  3607
    ConfigMapName:           kube-root-ca.crt
    ConfigMapOptional:       <nil>
    DownwardAPI:             true
QoS Class:                   BestEffort
Node-Selectors:              <none>
Tolerations:                 node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                             node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:
  Type     Reason            Age   From               Message
  ----     ------            ----  ----               -------
  Warning  FailedScheduling  47s   default-scheduler  0/3 nodes are available: 1 node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2 node(s) didn't match Pod's node affinity/selector. preemption: 0/3 nodes are available: 3 Preemption is not helpful for scheduling.
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl describe pod mavenweb-affinity-deployment-5f7bfbcd4-qnwfc
Name:             mavenweb-affinity-deployment-5f7bfbcd4-qnwfc
Namespace:        default
Priority:         0
Service Account:  default
Node:             <none>
Labels:           app=maven
                  pod-template-hash=5f7bfbcd4
Annotations:      <none>
Status:           Pending
IP:               
IPs:              <none>
Controlled By:    ReplicaSet/mavenweb-affinity-deployment-5f7bfbcd4
Containers:
  mavenwebapp-container:
    Image:        dockeruma03/maven-web-app:1
    Port:         8080/TCP
    Host Port:    0/TCP
    Environment:  <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-krbpr (ro)
Conditions:
  Type           Status
  PodScheduled   False 
Volumes:
  kube-api-access-krbpr:
    Type:                    Projected (a volume that contains injected data from multiple sources)
    TokenExpirationSeconds:  3607
    ConfigMapName:           kube-root-ca.crt
    ConfigMapOptional:       <nil>
    DownwardAPI:             true
QoS Class:                   BestEffort
Node-Selectors:              <none>
Tolerations:                 node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                             node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:
  Type     Reason            Age   From               Message
  ----     ------            ----  ----               -------
  Warning  FailedScheduling  74s   default-scheduler  0/3 nodes are available: 1 node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2 node(s) didn't match Pod's node affinity/selector. preemption: 0/3 nodes are available: 3 Preemption is not helpful for scheduling.
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                               READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-5bc8ccc575-h87cn   0/1     Pending   0          89s
pod/javaweb-affinity-deployment-5bc8ccc575-hxhjq   0/1     Pending   0          89s
pod/mavenweb-affinity-deployment-5f7bfbcd4-lvxds   0/1     Pending   0          89s
pod/mavenweb-affinity-deployment-5f7bfbcd4-qnwfc   0/1     Pending   0          89s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   89s
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        8m5s
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   89s

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    0/2     2            0           89s
deployment.apps/mavenweb-affinity-deployment   0/2     2            0           89s

NAME                                                     DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575   2         2         0       89s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4   2         2         0       89s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ nano java-maven-affinity.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ cat java-maven-affinity.yaml 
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
              - key: name    #app
                operator: In
                values:
                - Java-worker1  #java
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
              - key: nanme #app
                operator: In
                values:
                - Java-worker2  #maven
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl apply -f java-maven-affinity.yaml
deployment.apps/javaweb-affinity-deployment configured
deployment.apps/mavenweb-affinity-deployment configured
service/java-svc unchanged
service/maven-svc unchanged
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                                READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-55d64fdbbc-272nj    1/1     Running   0          6s
pod/javaweb-affinity-deployment-55d64fdbbc-c87tf    1/1     Running   0          5s
pod/mavenweb-affinity-deployment-595f744cb8-7zdw6   0/1     Pending   0          6s
pod/mavenweb-affinity-deployment-5f7bfbcd4-lvxds    0/1     Pending   0          5m43s
pod/mavenweb-affinity-deployment-5f7bfbcd4-qnwfc    0/1     Pending   0          5m43s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   5m43s
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        12m
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   5m43s

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    2/2     2            2           5m43s
deployment.apps/mavenweb-affinity-deployment   0/2     1            0           5m43s

NAME                                                      DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-55d64fdbbc    2         2         2       6s
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575    0         0         0       5m43s
replicaset.apps/mavenweb-affinity-deployment-595f744cb8   1         1         0       6s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4    2         2         0       5m43s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                                READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-55d64fdbbc-272nj    1/1     Running   0          25s
pod/javaweb-affinity-deployment-55d64fdbbc-c87tf    1/1     Running   0          24s
pod/mavenweb-affinity-deployment-595f744cb8-7zdw6   0/1     Pending   0          25s
pod/mavenweb-affinity-deployment-5f7bfbcd4-lvxds    0/1     Pending   0          6m2s
pod/mavenweb-affinity-deployment-5f7bfbcd4-qnwfc    0/1     Pending   0          6m2s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   6m2s
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        12m
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   6m2s

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    2/2     2            2           6m2s
deployment.apps/mavenweb-affinity-deployment   0/2     1            0           6m2s

NAME                                                      DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-55d64fdbbc    2         2         2       25s
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575    0         0         0       6m2s
replicaset.apps/mavenweb-affinity-deployment-595f744cb8   1         1         0       25s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4    2         2         0       6m2s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ nano java-maven-affinity.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ cat java-maven-affinity.yaml 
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
              - key: name    #app
                operator: In
                values:
                - Java-worker1  #java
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
              - key: name #app
                operator: In
                values:
                - Java-worker2  #maven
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                                READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-55d64fdbbc-272nj    1/1     Running   0          2m53s
pod/javaweb-affinity-deployment-55d64fdbbc-c87tf    1/1     Running   0          2m52s
pod/mavenweb-affinity-deployment-595f744cb8-7zdw6   0/1     Pending   0          2m53s
pod/mavenweb-affinity-deployment-5f7bfbcd4-lvxds    0/1     Pending   0          8m30s
pod/mavenweb-affinity-deployment-5f7bfbcd4-qnwfc    0/1     Pending   0          8m30s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   8m30s
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        15m
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   8m30s

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    2/2     2            2           8m30s
deployment.apps/mavenweb-affinity-deployment   0/2     1            0           8m30s

NAME                                                      DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-55d64fdbbc    2         2         2       2m53s
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575    0         0         0       8m30s
replicaset.apps/mavenweb-affinity-deployment-595f744cb8   1         1         0       2m53s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4    2         2         0       8m30s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                                READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-55d64fdbbc-272nj    1/1     Running   0          3m4s
pod/javaweb-affinity-deployment-55d64fdbbc-c87tf    1/1     Running   0          3m3s
pod/mavenweb-affinity-deployment-595f744cb8-7zdw6   0/1     Pending   0          3m4s
pod/mavenweb-affinity-deployment-5f7bfbcd4-lvxds    0/1     Pending   0          8m41s
pod/mavenweb-affinity-deployment-5f7bfbcd4-qnwfc    0/1     Pending   0          8m41s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   8m41s
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        15m
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   8m41s

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    2/2     2            2           8m41s
deployment.apps/mavenweb-affinity-deployment   0/2     1            0           8m41s

NAME                                                      DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-55d64fdbbc    2         2         2       3m4s
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575    0         0         0       8m41s
replicaset.apps/mavenweb-affinity-deployment-595f744cb8   1         1         0       3m4s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4    2         2         0       8m41s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ nano java-maven-affinity.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ cat java-maven-affinity.yaml 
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
              - key: name    #app
                operator: In
                values:
                - Java-worker1  #java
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
              - key: name #app
                operator: In
                values:
                - Java-worker2  #maven
          requiredDuringSchedulingIgnoredDuringExecution:  # Still hard requirement
            nodeSelectorTerms:
            - matchExpressions:
              - key: name #app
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                                READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-55d64fdbbc-272nj    1/1     Running   0          4m9s
pod/javaweb-affinity-deployment-55d64fdbbc-c87tf    1/1     Running   0          4m8s
pod/mavenweb-affinity-deployment-595f744cb8-7zdw6   0/1     Pending   0          4m9s
pod/mavenweb-affinity-deployment-5f7bfbcd4-lvxds    0/1     Pending   0          9m46s
pod/mavenweb-affinity-deployment-5f7bfbcd4-qnwfc    0/1     Pending   0          9m46s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   9m46s
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        16m
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   9m46s

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    2/2     2            2           9m46s
deployment.apps/mavenweb-affinity-deployment   0/2     1            0           9m46s

NAME                                                      DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-55d64fdbbc    2         2         2       4m9s
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575    0         0         0       9m46s
replicaset.apps/mavenweb-affinity-deployment-595f744cb8   1         1         0       4m9s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4    2         2         0       9m46s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                                READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-55d64fdbbc-272nj    1/1     Running   0          4m20s
pod/javaweb-affinity-deployment-55d64fdbbc-c87tf    1/1     Running   0          4m19s
pod/mavenweb-affinity-deployment-595f744cb8-7zdw6   0/1     Pending   0          4m20s
pod/mavenweb-affinity-deployment-5f7bfbcd4-lvxds    0/1     Pending   0          9m57s
pod/mavenweb-affinity-deployment-5f7bfbcd4-qnwfc    0/1     Pending   0          9m57s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   9m57s
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        16m
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   9m57s

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    2/2     2            2           9m57s
deployment.apps/mavenweb-affinity-deployment   0/2     1            0           9m57s

NAME                                                      DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-55d64fdbbc    2         2         2       4m20s
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575    0         0         0       9m57s
replicaset.apps/mavenweb-affinity-deployment-595f744cb8   1         1         0       4m20s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4    2         2         0       9m57s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl describe pod mavenweb-affinity-deployment-595f744cb8-7zdw6
Name:             mavenweb-affinity-deployment-595f744cb8-7zdw6
Namespace:        default
Priority:         0
Service Account:  default
Node:             <none>
Labels:           app=maven
                  pod-template-hash=595f744cb8
Annotations:      <none>
Status:           Pending
IP:               
IPs:              <none>
Controlled By:    ReplicaSet/mavenweb-affinity-deployment-595f744cb8
Containers:
  mavenwebapp-container:
    Image:        dockeruma03/maven-web-app:1
    Port:         8080/TCP
    Host Port:    0/TCP
    Environment:  <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-hf8mm (ro)
Conditions:
  Type           Status
  PodScheduled   False 
Volumes:
  kube-api-access-hf8mm:
    Type:                    Projected (a volume that contains injected data from multiple sources)
    TokenExpirationSeconds:  3607
    ConfigMapName:           kube-root-ca.crt
    ConfigMapOptional:       <nil>
    DownwardAPI:             true
QoS Class:                   BestEffort
Node-Selectors:              <none>
Tolerations:                 node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                             node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:
  Type     Reason            Age   From               Message
  ----     ------            ----  ----               -------
  Warning  FailedScheduling  5m2s  default-scheduler  0/3 nodes are available: 1 node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2 node(s) didn't match Pod's node affinity/selector. preemption: 0/3 nodes are available: 3 Preemption is not helpful for scheduling.
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                                READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-55d64fdbbc-272nj    1/1     Running   0          5m45s
pod/javaweb-affinity-deployment-55d64fdbbc-c87tf    1/1     Running   0          5m44s
pod/mavenweb-affinity-deployment-595f744cb8-7zdw6   0/1     Pending   0          5m45s
pod/mavenweb-affinity-deployment-5f7bfbcd4-lvxds    0/1     Pending   0          11m
pod/mavenweb-affinity-deployment-5f7bfbcd4-qnwfc    0/1     Pending   0          11m

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   11m
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        17m
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   11m

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    2/2     2            2           11m
deployment.apps/mavenweb-affinity-deployment   0/2     1            0           11m

NAME                                                      DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-55d64fdbbc    2         2         2       5m45s
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575    0         0         0       11m
replicaset.apps/mavenweb-affinity-deployment-595f744cb8   1         1         0       5m45s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4    2         2         0       11m
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl describe pod mavenweb-affinity-deployment-5f7bfbcd4-qnwfc
Name:             mavenweb-affinity-deployment-5f7bfbcd4-qnwfc
Namespace:        default
Priority:         0
Service Account:  default
Node:             <none>
Labels:           app=maven
                  pod-template-hash=5f7bfbcd4
Annotations:      <none>
Status:           Pending
IP:               
IPs:              <none>
Controlled By:    ReplicaSet/mavenweb-affinity-deployment-5f7bfbcd4
Containers:
  mavenwebapp-container:
    Image:        dockeruma03/maven-web-app:1
    Port:         8080/TCP
    Host Port:    0/TCP
    Environment:  <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-krbpr (ro)
Conditions:
  Type           Status
  PodScheduled   False 
Volumes:
  kube-api-access-krbpr:
    Type:                    Projected (a volume that contains injected data from multiple sources)
    TokenExpirationSeconds:  3607
    ConfigMapName:           kube-root-ca.crt
    ConfigMapOptional:       <nil>
    DownwardAPI:             true
QoS Class:                   BestEffort
Node-Selectors:              <none>
Tolerations:                 node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                             node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:
  Type     Reason            Age                From               Message
  ----     ------            ----               ----               -------
  Warning  FailedScheduling  89s (x3 over 11m)  default-scheduler  0/3 nodes are available: 1 node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2 node(s) didn't match Pod's node affinity/selector. preemption: 0/3 nodes are available: 3 Preemption is not helpful for scheduling.
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ cat java-maven-affinity.yaml 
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
              - key: name    #app
                operator: In
                values:
                - Java-worker1  #java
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
              - key: name #app
                operator: In
                values:
                - Java-worker2  #maven
          requiredDuringSchedulingIgnoredDuringExecution:  # Still hard requirement
            nodeSelectorTerms:
            - matchExpressions:
              - key: name #app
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ nano java-maven-affinity.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl apply -f java-maven-affinity.yaml
deployment.apps/javaweb-affinity-deployment unchanged
deployment.apps/mavenweb-affinity-deployment configured
service/java-svc unchanged
service/maven-svc unchanged
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ kubectl get all
NAME                                                READY   STATUS    RESTARTS   AGE
pod/javaweb-affinity-deployment-55d64fdbbc-272nj    1/1     Running   0          12m
pod/javaweb-affinity-deployment-55d64fdbbc-c87tf    1/1     Running   0          12m
pod/mavenweb-affinity-deployment-5cf4d78bb5-6z4z9   1/1     Running   0          5s
pod/mavenweb-affinity-deployment-5cf4d78bb5-nk76r   1/1     Running   0          6s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.108.223.215   <none>        80:32767/TCP   18m
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        24m
service/maven-svc    NodePort    10.106.86.19     <none>        80:32760/TCP   18m

NAME                                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-affinity-deployment    2/2     2            2           18m
deployment.apps/mavenweb-affinity-deployment   2/2     2            2           18m

NAME                                                      DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-affinity-deployment-55d64fdbbc    2         2         2       12m
replicaset.apps/javaweb-affinity-deployment-5bc8ccc575    0         0         0       18m
replicaset.apps/mavenweb-affinity-deployment-595f744cb8   0         0         0       12m
replicaset.apps/mavenweb-affinity-deployment-5cf4d78bb5   2         2         2       6s
replicaset.apps/mavenweb-affinity-deployment-5f7bfbcd4    0         0         0       18m
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-affinity$ cat java-maven-affinity.yaml 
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
              - key: name    #app
                operator: In
                values:
                - Java-worker1  #java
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
              - key: name #app
                operator: In
                values:
                - Java-worker2  #maven
          requiredDuringSchedulingIgnoredDuringExecution:  # Still hard requirement
            nodeSelectorTerms:
            - matchExpressions:
              - key: name #app
                operator: In  #Exists  # Node must have 'app' label
                values:
                - Java-worker2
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
