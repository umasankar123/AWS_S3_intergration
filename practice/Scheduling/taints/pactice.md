 kubectl get nodes
NAME            STATUS   ROLES           AGE     VERSION
ip-10-0-1-120   Ready    control-plane   2d14h   v1.30.14
ip-10-0-1-139   Ready    <none>          2d14h   v1.30.14
ip-10-0-1-210   Ready    <none>          2d14h   v1.30.14
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl describe nodes ip-10-0-1-139 | grep Taints
Taints:             <none>
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl describe nodes ip-10-0-1-210 | grep Taints
Taints:             <none>
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl describe nodes ip-10-0-1-120 | grep Taints
Taints:             node-role.kubernetes.io/control-plane:NoSchedule
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ nano java-maven-taints.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl apply -f java-maven-taints.yaml
deployment.apps/javaweb-taint-deployment created
deployment.apps/mavenweb-taint-deployment created
service/java-svc created
service/maven-svc created
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl get all
NAME                                             READY   STATUS    RESTARTS   AGE
pod/javaweb-taint-deployment-5cfd796c-ddz2f      1/1     Running   0          15s
pod/javaweb-taint-deployment-5cfd796c-r88lj      1/1     Running   0          15s
pod/mavenweb-taint-deployment-69ccbc7b65-rv767   1/1     Running   0          15s
pod/mavenweb-taint-deployment-69ccbc7b65-zsl4s   1/1     Running   0          15s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.104.121.20   <none>        80:32767/TCP   15s
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        15h
service/maven-svc    NodePort    10.110.255.23   <none>        80:32760/TCP   15s

NAME                                        READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-taint-deployment    2/2     2            2           15s
deployment.apps/mavenweb-taint-deployment   2/2     2            2           15s

NAME                                                   DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-taint-deployment-5cfd796c      2         2         2       15s
replicaset.apps/mavenweb-taint-deployment-69ccbc7b65   2         2         2       15s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl get pods -o wide
NAME                                         READY   STATUS    RESTARTS   AGE   IP             NODE            NOMINATED NODE   READINESS GATES
javaweb-taint-deployment-5cfd796c-ddz2f      1/1     Running   0          29s   10.244.2.135   ip-10-0-1-139   <none>           <none>
javaweb-taint-deployment-5cfd796c-r88lj      1/1     Running   0          29s   10.244.1.146   ip-10-0-1-210   <none>           <none>
mavenweb-taint-deployment-69ccbc7b65-rv767   1/1     Running   0          29s   10.244.1.145   ip-10-0-1-210   <none>           <none>
mavenweb-taint-deployment-69ccbc7b65-zsl4s   1/1     Running   0          29s   10.244.2.136   ip-10-0-1-139   <none>           <none>
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl taint nodes ip-10-0-1-139 app=java:NoSchedule
node/ip-10-0-1-139 tainted
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl taint nodes ip-10-0-1-210 app=maven:NoSchedule
node/ip-10-0-1-210 tainted
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl describe nodes ip-10-0-1-139 | grep Taints
kubectl describe nodes ip-10-0-1-210 | grep Taints
Taints:             app=java:NoSchedule
Taints:             app=maven:NoSchedule
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl get pods -o wide
NAME                                         READY   STATUS    RESTARTS   AGE    IP             NODE            NOMINATED NODE   READINESS GATES
javaweb-taint-deployment-5cfd796c-ddz2f      1/1     Running   0          105s   10.244.2.135   ip-10-0-1-139   <none>           <none>
javaweb-taint-deployment-5cfd796c-r88lj      1/1     Running   0          105s   10.244.1.146   ip-10-0-1-210   <none>           <none>
mavenweb-taint-deployment-69ccbc7b65-rv767   1/1     Running   0          105s   10.244.1.145   ip-10-0-1-210   <none>           <none>
mavenweb-taint-deployment-69ccbc7b65-zsl4s   1/1     Running   0          105s   10.244.2.136   ip-10-0-1-139   <none>           <none>
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl delete all --all
pod "javaweb-taint-deployment-5cfd796c-ddz2f" deleted
pod "javaweb-taint-deployment-5cfd796c-r88lj" deleted
pod "mavenweb-taint-deployment-69ccbc7b65-rv767" deleted
pod "mavenweb-taint-deployment-69ccbc7b65-zsl4s" deleted
service "java-svc" deleted
service "kubernetes" deleted
service "maven-svc" deleted
deployment.apps "javaweb-taint-deployment" deleted
deployment.apps "mavenweb-taint-deployment" deleted
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl apply -f java-maven-taints.yaml
deployment.apps/javaweb-taint-deployment created
deployment.apps/mavenweb-taint-deployment created
service/java-svc created
service/maven-svc created
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl get pods -o wide
NAME                                         READY   STATUS    RESTARTS   AGE   IP             NODE            NOMINATED NODE   READINESS GATES
javaweb-taint-deployment-5cfd796c-hgsmc      1/1     Running   0          5s    10.244.2.137   ip-10-0-1-139   <none>           <none>
javaweb-taint-deployment-5cfd796c-n4h4g      1/1     Running   0          5s    10.244.2.138   ip-10-0-1-139   <none>           <none>
mavenweb-taint-deployment-69ccbc7b65-9k2xr   1/1     Running   0          5s    10.244.1.148   ip-10-0-1-210   <none>           <none>
mavenweb-taint-deployment-69ccbc7b65-j8rj2   1/1     Running   0          5s    10.244.1.147   ip-10-0-1-210   <none>           <none>
---------------------------------------------------------------------------------------------------------------------------------------------
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ nano README.md 
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl describe node ip-10-0-1-120 | grep Taints
Taints:             node-role.kubernetes.io/control-plane:NoSchedule
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ nano nginx-on-master.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl apply -f nginx-on-master.yaml
deployment.apps/nginx-on-master created
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl get pods -o wide
NAME                               READY   STATUS    RESTARTS   AGE   IP            NODE            NOMINATED NODE   READINESS GATES
nginx-on-master-59dc985ddb-dkk27   1/1     Running   0          8s    10.244.0.20   ip-10-0-1-120   <none>           <none>
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ cat nginx-on-master.yaml 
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl delete all --all
pod "nginx-on-master-59dc985ddb-dkk27" deleted
service "kubernetes" deleted
deployment.apps "nginx-on-master" deleted
replicaset.apps "nginx-on-master-59dc985ddb" deleted
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ nano nginx-on-master.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ cat nginx-on-master.yaml 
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
     #tolerations:
     #- key: "node-role.kubernetes.io/control-plane"
      # operator: "Exists"
       #effect: "NoSchedule"
      containers:
      - name: nginx
        image: nginx:1.25
        ports:
        - containerPort: 80
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl apply -f nginx-on-master.yaml
deployment.apps/nginx-on-master created
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl get pods -o wide
NAME                               READY   STATUS    RESTARTS   AGE   IP       NODE     NOMINATED NODE   READINESS GATES
nginx-on-master-77778dc6b9-chvlm   0/1     Pending   0          16s   <none>   <none>   <none>           <none>
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl describe pod nginx-on-master-77778dc6b9-chvlm
Name:             nginx-on-master-77778dc6b9-chvlm
Namespace:        default
Priority:         0
Service Account:  default
Node:             <none>
Labels:           app=nginx
                  pod-template-hash=77778dc6b9
Annotations:      <none>
Status:           Pending
IP:               
IPs:              <none>
Controlled By:    ReplicaSet/nginx-on-master-77778dc6b9
Containers:
  nginx:
    Image:        nginx:1.25
    Port:         80/TCP
    Host Port:    0/TCP
    Environment:  <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-hsxht (ro)
Conditions:
  Type           Status
  PodScheduled   False 
Volumes:
  kube-api-access-hsxht:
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
  Warning  FailedScheduling  34s   default-scheduler  0/3 nodes are available: 1 node(s) had untolerated taint {app: java}, 1 node(s) had untolerated taint {app: maven}, 1 node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }. preemption: 0/3 nodes are available: 3 Preemption is not helpful for scheduling.
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ nano nginx-on-master.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ cat nginx-on-master.yaml 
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl apply -f nginx-on-master.yaml
deployment.apps/nginx-on-master configured
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/taints$ kubectl get pods -o wide
NAME                               READY   STATUS    RESTARTS   AGE   IP            NODE            NOMINATED NODE   READINESS GATES
nginx-on-master-59dc985ddb-7hk99   1/1     Running   0          6s    10.244.0.21   ip-10-0-1-120   <none>           <none>

