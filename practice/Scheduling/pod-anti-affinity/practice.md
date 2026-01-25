ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ nano java-maven-podantiaffinity.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ kubectl apply -f java-maven-podantiaffinity.yaml
Error from server (BadRequest): error when creating "java-maven-podantiaffinity.yaml": Deployment in version "v1" cannot be handled as a Deployment: json: cannot unmarshal array into Go struct field Affinity.spec.template.spec.affinity.podAffinity of type v1.PodAffinity
Error from server (BadRequest): error when creating "java-maven-podantiaffinity.yaml": Deployment in version "v1" cannot be handled as a Deployment: json: cannot unmarshal array into Go struct field Affinity.spec.template.spec.affinity.podAntiAffinity of type v1.PodAntiAffinity
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ ls
java-maven-podantiaffinity.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ rm -rf java-maven-podantiaffinity.yaml 
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ nano java-maven-podantiaffinity.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ kubectl apply -f java-maven-podantiaffinity.yaml
deployment.apps/javaweb-podaffinity-deployment created
service/java-svc created
service/maven-svc created
The Deployment "mavenweb-podaffinity-deployment" is invalid: spec.template.spec.affinity.podAntiAffinity.preferredDuringSchedulingIgnoredDuringExecution[0].podAffinityTerm.labelSelector.matchExpressions[0].values[0]: Invalid value: "java,maven": a valid label must be an empty string or consist of alphanumeric characters, '-', '_' or '.', and must start and end with an alphanumeric character (e.g. 'MyValue',  or 'my_value',  or '12345', regex used for validation is '(([A-Za-z0-9][-A-Za-z0-9_.]*)?[A-Za-z0-9])?')
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ cat java-maven-podantiaffinity.yaml 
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ nano java-maven-podantiaffinity.yaml
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ cat java-maven-podantiaffinity.yaml 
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
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ kubectl apply -f java-maven-podantiaffinity.yaml
deployment.apps/javaweb-podaffinity-deployment unchanged
deployment.apps/mavenweb-podaffinity-deployment created
service/java-svc unchanged
service/maven-svc unchanged
ubuntu@ip-10-0-1-10:~/Java-web-app/practice/Scheduling/pod-anti-affinity$ kubectl get all -o wide
NAME                                                   READY   STATUS    RESTARTS   AGE     IP             NODE            NOMINATED NODE   READINESS GATES
pod/javaweb-podaffinity-deployment-85f65965db-n8rw5    1/1     Running   0          2m31s   10.244.1.140   ip-10-0-1-210   <none>           <none>
pod/javaweb-podaffinity-deployment-85f65965db-nt8qw    1/1     Running   0          2m31s   10.244.1.139   ip-10-0-1-210   <none>           <none>
pod/mavenweb-podaffinity-deployment-569869cccb-mbcp7   1/1     Running   0          17s     10.244.2.132   ip-10-0-1-139   <none>           <none>
pod/mavenweb-podaffinity-deployment-569869cccb-mbj64   1/1     Running   0          17s     10.244.2.131   ip-10-0-1-139   <none>           <none>

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE     SELECTOR
service/java-svc     NodePort    10.99.233.228   <none>        80:32767/TCP   2m31s   app=java
service/kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP        19m     <none>
service/maven-svc    NodePort    10.100.239.72   <none>        80:32760/TCP   2m31s   app=maven

NAME                                              READY   UP-TO-DATE   AVAILABLE   AGE     CONTAINERS              IMAGES                        SELECTOR
deployment.apps/javaweb-podaffinity-deployment    2/2     2            2           2m31s   javawebapp-container    dockeruma03/java-web-app:1    app=java
deployment.apps/mavenweb-podaffinity-deployment   2/2     2            2           17s     mavenwebapp-container   dockeruma03/maven-web-app:1   app=maven

NAME                                                         DESIRED   CURRENT   READY   AGE     CONTAINERS              IMAGES                        SELECTOR
replicaset.apps/javaweb-podaffinity-deployment-85f65965db    2         2         2       2m31s   javawebapp-container    dockeruma03/java-web-app:1    app=java,pod-template-hash=85f65965db
replicaset.apps/mavenweb-podaffinity-deployment-569869cccb   2         2         2       17s     mavenwebapp-container   dockeruma03/maven-web-app:1   app=maven,pod-template-hash=569869cccb
