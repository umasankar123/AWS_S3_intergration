ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-affinity$ nano java-maven-podaffinity-together.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-affinity$ kubectl apply -f java-maven-podaffinity-together.yaml
deployment.apps/javaweb-podaffinity-maven created
deployment.apps/mavenweb-podaffinity-java created
service/java-svc created
service/maven-svc created
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-affinity$ cat java-maven-podaffinity-together.yaml 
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-affinity$ kubectl get all
NAME                                             READY   STATUS    RESTARTS   AGE
pod/javaweb-podaffinity-maven-6d55987fd4-5r97v   1/1     Running   0          26s
pod/javaweb-podaffinity-maven-6d55987fd4-z8qvm   1/1     Running   0          26s
pod/mavenweb-podaffinity-java-757c9bf797-77nmb   1/1     Running   0          26s
pod/mavenweb-podaffinity-java-757c9bf797-qw4rc   1/1     Running   0          26s

NAME                 TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)        AGE
service/java-svc     NodePort    10.97.61.94      <none>        80:32767/TCP   26s
service/kubernetes   ClusterIP   10.96.0.1        <none>        443/TCP        81s
service/maven-svc    NodePort    10.107.215.166   <none>        80:32760/TCP   26s

NAME                                        READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/javaweb-podaffinity-maven   2/2     2            2           26s
deployment.apps/mavenweb-podaffinity-java   2/2     2            2           26s

NAME                                                   DESIRED   CURRENT   READY   AGE
replicaset.apps/javaweb-podaffinity-maven-6d55987fd4   2         2         2       26s
replicaset.apps/mavenweb-podaffinity-java-757c9bf797   2         2         2       26s
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-affinity$ kubectl get pods -o wide
NAME                                         READY   STATUS    RESTARTS   AGE   IP             NODE            NOMINATED NODE   READINESS GATES
javaweb-podaffinity-maven-6d55987fd4-5r97v   1/1     Running   0          40s   10.244.1.143   ip-10-0-1-210   <none>           <none>
javaweb-podaffinity-maven-6d55987fd4-z8qvm   1/1     Running   0          40s   10.244.1.141   ip-10-0-1-210   <none>           <none>
mavenweb-podaffinity-java-757c9bf797-77nmb   1/1     Running   0          40s   10.244.1.142   ip-10-0-1-210   <none>           <none>
mavenweb-podaffinity-java-757c9bf797-qw4rc   1/1     Running   0          40s   10.244.1.144   ip-10-0-1-210   <none>           <none>
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-affinity$ kubectl delete all --all
pod "javaweb-podaffinity-maven-6d55987fd4-5r97v" deleted
pod "javaweb-podaffinity-maven-6d55987fd4-z8qvm" deleted
pod "mavenweb-podaffinity-java-757c9bf797-77nmb" deleted
pod "mavenweb-podaffinity-java-757c9bf797-qw4rc" deleted
service "java-svc" deleted
service "kubernetes" deleted
service "maven-svc" deleted
deployment.apps "javaweb-podaffinity-maven" deleted
deployment.apps "mavenweb-podaffinity-java" deleted
replicaset.apps "mavenweb-podaffinity-java-757c9bf797" deleted
