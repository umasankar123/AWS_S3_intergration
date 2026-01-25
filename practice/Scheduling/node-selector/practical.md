ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get all
NAME                                       READY   STATUS    RESTARTS   AGE
pod/javaweb-deployment-7ccf8474f9-bsddk    0/1     Pending   0          3m59s
pod/javaweb-deployment-7ccf8474f9-lvpn6    0/1     Pending   0          3m59s
pod/mavenweb-deployment-5d7ccf8cdc-8n4mk   0/1     Pending   0          3m59s
pod/mavenweb-deployment-5d7ccf8cdc-k7s2r   0/1     Pending   0          3m59s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.103.69.250   <none>        80:32767/TCP   3m59s
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        22m
service/maven-svc    NodePort    10.98.84.60     <none>        80:32760/TCP   3m16s

NAME                                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-deployment    0/2     2            0           3m59s
deployment.apps/mavenweb-deployment   0/2     2            0           3m59s

NAME                                             DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-deployment-7ccf8474f9    2         2         0       3m59s
replicaset.apps/mavenweb-deployment-5d7ccf8cdc   2         2         0       3m59s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get nodes
NAME            STATUS   ROLES           AGE   VERSION
ip-10-0-1-120   Ready    control-plane   45h   v1.30.14
ip-10-0-1-139   Ready    <none>          45h   v1.30.14
ip-10-0-1-210   Ready    <none>          45h   v1.30.14
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get nodes --show-labels
NAME            STATUS   ROLES           AGE   VERSION    LABELS
ip-10-0-1-120   Ready    control-plane   45h   v1.30.14   beta.kubernetes.io/arch=amd64,beta.kubernetes.io/os=linux,kubernetes.io/arch=amd64,kubernetes.io/hostname=ip-10-0-1-120,kubernetes.io/os=linux,node-role.kubernetes.io/control-plane=,node.kubernetes.io/exclude-from-external-load-balancers=
ip-10-0-1-139   Ready    <none>          45h   v1.30.14   beta.kubernetes.io/arch=amd64,beta.kubernetes.io/os=linux,kubernetes.io/arch=amd64,kubernetes.io/hostname=ip-10-0-1-139,kubernetes.io/os=linux
ip-10-0-1-210   Ready    <none>          45h   v1.30.14   beta.kubernetes.io/arch=amd64,beta.kubernetes.io/os=linux,kubernetes.io/arch=amd64,kubernetes.io/hostname=ip-10-0-1-210,kubernetes.io/os=linux
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl label nodes ip-10-0-1-139 name=Java-worker1
node/ip-10-0-1-139 labeled
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl label nodes ip-10-0-1-210 name=Java-worker2
node/ip-10-0-1-210 labeled
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get nodes --show-labels
NAME            STATUS   ROLES           AGE   VERSION    LABELS
ip-10-0-1-120   Ready    control-plane   45h   v1.30.14   beta.kubernetes.io/arch=amd64,beta.kubernetes.io/os=linux,kubernetes.io/arch=amd64,kubernetes.io/hostname=ip-10-0-1-120,kubernetes.io/os=linux,node-role.kubernetes.io/control-plane=,node.kubernetes.io/exclude-from-external-load-balancers=
ip-10-0-1-139   Ready    <none>          45h   v1.30.14   beta.kubernetes.io/arch=amd64,beta.kubernetes.io/os=linux,kubernetes.io/arch=amd64,kubernetes.io/hostname=ip-10-0-1-139,kubernetes.io/os=linux,name=Java-worker1
ip-10-0-1-210   Ready    <none>          45h   v1.30.14   beta.kubernetes.io/arch=amd64,beta.kubernetes.io/os=linux,kubernetes.io/arch=amd64,kubernetes.io/hostname=ip-10-0-1-210,kubernetes.io/os=linux,name=Java-worker2
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get all
NAME                                       READY   STATUS    RESTARTS   AGE
pod/javaweb-deployment-7ccf8474f9-bsddk    0/1     Pending   0          9m55s
pod/javaweb-deployment-7ccf8474f9-lvpn6    0/1     Pending   0          9m55s
pod/mavenweb-deployment-5d7ccf8cdc-8n4mk   0/1     Pending   0          9m55s
pod/mavenweb-deployment-5d7ccf8cdc-k7s2r   0/1     Pending   0          9m55s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.103.69.250   <none>        80:32767/TCP   9m55s
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        28m
service/maven-svc    NodePort    10.98.84.60     <none>        80:32760/TCP   9m12s

NAME                                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-deployment    0/2     2            0           9m55s
deployment.apps/mavenweb-deployment   0/2     2            0           9m55s

NAME                                             DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-deployment-7ccf8474f9    2         2         0       9m55s
replicaset.apps/mavenweb-deployment-5d7ccf8cdc   2         2         0       9m55s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ cat java-maven-deployments.yaml 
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
    nodePort: 32760
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl describe pod mavenweb-deployment-5d7ccf8cdc-8n4mk
Name:             mavenweb-deployment-5d7ccf8cdc-8n4mk
Namespace:        default
Priority:         0
Service Account:  default
Node:             <none>
Labels:           app=maven
                  pod-template-hash=5d7ccf8cdc
Annotations:      <none>
Status:           Pending
IP:               
IPs:              <none>
Controlled By:    ReplicaSet/mavenweb-deployment-5d7ccf8cdc
Containers:
  mavenwebapp-container:
    Image:      dockeruma03/maven-web-app:1
    Port:       8080/TCP
    Host Port:  0/TCP
    Limits:
      cpu:     500m
      memory:  512Mi
    Requests:
      cpu:        250m
      memory:     256Mi
    Environment:  <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-dhxzd (ro)
Conditions:
  Type           Status
  PodScheduled   False 
Volumes:
  kube-api-access-dhxzd:
    Type:                    Projected (a volume that contains injected data from multiple sources)
    TokenExpirationSeconds:  3607
    ConfigMapName:           kube-root-ca.crt
    ConfigMapOptional:       <nil>
    DownwardAPI:             true
QoS Class:                   Burstable
Node-Selectors:              app=maven
Tolerations:                 node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                             node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:
  Type     Reason            Age                From               Message
  ----     ------            ----               ----               -------
  Warning  FailedScheduling  36s (x3 over 10m)  default-scheduler  0/3 nodes are available: 1 node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2 node(s) didn't match Pod's node affinity/selector. preemption: 0/3 nodes are available: 3 Preemption is not helpful for scheduling.
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl describe pod javaweb-deployment-7ccf8474f9-bsddk
Name:             javaweb-deployment-7ccf8474f9-bsddk
Namespace:        default
Priority:         0
Service Account:  default
Node:             <none>
Labels:           app=java
                  pod-template-hash=7ccf8474f9
Annotations:      <none>
Status:           Pending
IP:               
IPs:              <none>
Controlled By:    ReplicaSet/javaweb-deployment-7ccf8474f9
Containers:
  javawebapp-container:
    Image:      dockeruma03/java-web-app:1
    Port:       8080/TCP
    Host Port:  0/TCP
    Limits:
      cpu:     500m
      memory:  512Mi
    Requests:
      cpu:        250m
      memory:     256Mi
    Environment:  <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-v8d2f (ro)
Conditions:
  Type           Status
  PodScheduled   False 
Volumes:
  kube-api-access-v8d2f:
    Type:                    Projected (a volume that contains injected data from multiple sources)
    TokenExpirationSeconds:  3607
    ConfigMapName:           kube-root-ca.crt
    ConfigMapOptional:       <nil>
    DownwardAPI:             true
QoS Class:                   Burstable
Node-Selectors:              app=java
Tolerations:                 node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                             node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:
  Type     Reason            Age                From               Message
  ----     ------            ----               ----               -------
  Warning  FailedScheduling  64s (x3 over 11m)  default-scheduler  0/3 nodes are available: 1 node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2 node(s) didn't match Pod's node affinity/selector. preemption: 0/3 nodes are available: 3 Preemption is not helpful for scheduling.
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ nano java-maven-deployments.yaml 
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl apply -f java-maven-deployments.yaml
deployment.apps/javaweb-deployment configured
service/java-svc unchanged
deployment.apps/mavenweb-deployment configured
service/maven-svc unchanged
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get all
NAME                                       READY   STATUS              RESTARTS   AGE
pod/javaweb-deployment-57cbc7bf7c-nwfj9    0/1     ContainerCreating   0          6s
pod/javaweb-deployment-57cbc7bf7c-qv67c    0/1     ContainerCreating   0          6s
pod/javaweb-deployment-7ccf8474f9-lvpn6    0/1     Pending             0          16m
pod/mavenweb-deployment-5d7ccf8cdc-k7s2r   0/1     Pending             0          16m
pod/mavenweb-deployment-6cb8f8555-tqtgz    0/1     ContainerCreating   0          6s
pod/mavenweb-deployment-6cb8f8555-zcttr    0/1     ContainerCreating   0          6s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.103.69.250   <none>        80:32767/TCP   16m
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        34m
service/maven-svc    NodePort    10.98.84.60     <none>        80:32760/TCP   15m

NAME                                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-deployment    0/2     2            0           16m
deployment.apps/mavenweb-deployment   0/2     2            0           16m

NAME                                             DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-deployment-57cbc7bf7c    2         2         0       6s
replicaset.apps/javaweb-deployment-7ccf8474f9    1         1         0       16m
replicaset.apps/mavenweb-deployment-5d7ccf8cdc   1         1         0       16m
replicaset.apps/mavenweb-deployment-6cb8f8555    2         2         0       6s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get all
NAME                                       READY   STATUS    RESTARTS   AGE
pod/javaweb-deployment-57cbc7bf7c-nwfj9    1/1     Running   0          20s
pod/javaweb-deployment-57cbc7bf7c-qv67c    1/1     Running   0          20s
pod/javaweb-deployment-7ccf8474f9-lvpn6    0/1     Pending   0          16m
pod/mavenweb-deployment-5d7ccf8cdc-k7s2r   0/1     Pending   0          16m
pod/mavenweb-deployment-6cb8f8555-tqtgz    1/1     Running   0          20s
pod/mavenweb-deployment-6cb8f8555-zcttr    1/1     Running   0          20s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.103.69.250   <none>        80:32767/TCP   16m
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        34m
service/maven-svc    NodePort    10.98.84.60     <none>        80:32760/TCP   15m

NAME                                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-deployment    2/2     2            0           16m
deployment.apps/mavenweb-deployment   2/2     2            0           16m

NAME                                             DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-deployment-57cbc7bf7c    2         2         2       20s
replicaset.apps/javaweb-deployment-7ccf8474f9    1         1         0       16m
replicaset.apps/mavenweb-deployment-5d7ccf8cdc   1         1         0       16m
replicaset.apps/mavenweb-deployment-6cb8f8555    2         2         2       20s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get all
NAME                                       READY   STATUS    RESTARTS   AGE
pod/javaweb-deployment-57cbc7bf7c-nwfj9    1/1     Running   0          25s
pod/javaweb-deployment-57cbc7bf7c-qv67c    1/1     Running   0          25s
pod/javaweb-deployment-7ccf8474f9-lvpn6    0/1     Pending   0          16m
pod/mavenweb-deployment-5d7ccf8cdc-k7s2r   0/1     Pending   0          16m
pod/mavenweb-deployment-6cb8f8555-tqtgz    1/1     Running   0          25s
pod/mavenweb-deployment-6cb8f8555-zcttr    1/1     Running   0          25s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.103.69.250   <none>        80:32767/TCP   16m
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        35m
service/maven-svc    NodePort    10.98.84.60     <none>        80:32760/TCP   15m

NAME                                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-deployment    2/2     2            0           16m
deployment.apps/mavenweb-deployment   2/2     2            0           16m

NAME                                             DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-deployment-57cbc7bf7c    2         2         2       25s
replicaset.apps/javaweb-deployment-7ccf8474f9    1         1         0       16m
replicaset.apps/mavenweb-deployment-5d7ccf8cdc   1         1         0       16m
replicaset.apps/mavenweb-deployment-6cb8f8555    2         2         2       25s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get all
NAME                                       READY   STATUS    RESTARTS   AGE
pod/javaweb-deployment-57cbc7bf7c-nwfj9    1/1     Running   0          33s
pod/javaweb-deployment-57cbc7bf7c-qv67c    1/1     Running   0          33s
pod/javaweb-deployment-7ccf8474f9-lvpn6    0/1     Pending   0          16m
pod/mavenweb-deployment-5d7ccf8cdc-k7s2r   0/1     Pending   0          16m
pod/mavenweb-deployment-6cb8f8555-tqtgz    1/1     Running   0          33s
pod/mavenweb-deployment-6cb8f8555-zcttr    1/1     Running   0          33s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.103.69.250   <none>        80:32767/TCP   16m
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        35m
service/maven-svc    NodePort    10.98.84.60     <none>        80:32760/TCP   16m

NAME                                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-deployment    2/2     2            0           16m
deployment.apps/mavenweb-deployment   2/2     2            0           16m

NAME                                             DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-deployment-57cbc7bf7c    2         2         2       33s
replicaset.apps/javaweb-deployment-7ccf8474f9    1         1         0       16m
replicaset.apps/mavenweb-deployment-5d7ccf8cdc   1         1         0       16m
replicaset.apps/mavenweb-deployment-6cb8f8555    2         2         2       33s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get all
NAME                                       READY   STATUS    RESTARTS   AGE
pod/javaweb-deployment-57cbc7bf7c-nwfj9    1/1     Running   0          48s
pod/javaweb-deployment-57cbc7bf7c-qv67c    1/1     Running   0          48s
pod/javaweb-deployment-7ccf8474f9-lvpn6    0/1     Pending   0          17m
pod/mavenweb-deployment-5d7ccf8cdc-k7s2r   0/1     Pending   0          17m
pod/mavenweb-deployment-6cb8f8555-tqtgz    1/1     Running   0          48s
pod/mavenweb-deployment-6cb8f8555-zcttr    1/1     Running   0          48s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.103.69.250   <none>        80:32767/TCP   17m
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        35m
service/maven-svc    NodePort    10.98.84.60     <none>        80:32760/TCP   16m

NAME                                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-deployment    2/2     2            0           17m
deployment.apps/mavenweb-deployment   2/2     2            0           17m

NAME                                             DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-deployment-57cbc7bf7c    2         2         2       48s
replicaset.apps/javaweb-deployment-7ccf8474f9    1         1         0       17m
replicaset.apps/mavenweb-deployment-5d7ccf8cdc   1         1         0       17m
replicaset.apps/mavenweb-deployment-6cb8f8555    2         2         2       48s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ ls
java-maven-deployments.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ nano README.md
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/node-selector$ kubectl get all
NAME                                      READY   STATUS    RESTARTS   AGE
pod/javaweb-deployment-57cbc7bf7c-nwfj9   1/1     Running   0          3m23s
pod/javaweb-deployment-57cbc7bf7c-qv67c   1/1     Running   0          3m23s
pod/mavenweb-deployment-6cb8f8555-tqtgz   1/1     Running   0          3m23s
pod/mavenweb-deployment-6cb8f8555-zcttr   1/1     Running   0          3m23s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.103.69.250   <none>        80:32767/TCP   19m
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        37m
service/maven-svc    NodePort    10.98.84.60     <none>        80:32760/TCP   18m

NAME                                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-deployment    2/2     2            2           19m
deployment.apps/mavenweb-deployment   2/2     2            2           19m

NAME                                             DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-deployment-57cbc7bf7c    2         2         2       3m23s
replicaset.apps/javaweb-deployment-7ccf8474f9    0         0         0       19m
replicaset.apps/mavenweb-deployment-5d7ccf8cdc   0         0         0       19m
replicaset.apps/mavenweb-deployment-6cb8f8555    2         2         2       3m23s
