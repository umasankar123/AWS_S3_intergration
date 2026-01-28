ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ aws eks update-kubeconfig --region ap-south-1 --name Springapp
Added new context arn:aws:eks:ap-south-1:059549154358:cluster/Springapp to /home/ubuntu/.kube/config
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl config current-context
arn:aws:eks:ap-south-1:059549154358:cluster/Springapp
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl config use-context arn:aws:eks:ap-south-1:059549154358:cluster/Springapp
Switched to context "arn:aws:eks:ap-south-1:059549154358:cluster/Springapp".
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get nodes
kubectl get svc
NAME                  STATUS   ROLES    AGE   VERSION
i-074e47dfdaee21d0a   Ready    <none>   35m   v1.32.11-eks-3c60543
NAME         TYPE        CLUSTER-IP   EXTERNAL-IP   PORT(S)   AGE
kubernetes   ClusterIP   172.20.0.1   <none>        443/TCP   40m
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ cd ..
ubuntu@ip-172-31-0-245:~/Java-web-app/practice$ ls
Configmap-secrets  EKS  README.md     Scheduling    Statefulset.yml  ds.yml        pod.yml  readness-liveness  spring
Deployment.yml     HPA  Recreate.yml  SpringDP.yml  clusterip.yml    nodeport.yml  rc.yml   rs.yml             volumes
ubuntu@ip-172-31-0-245:~/Java-web-app/practice$ kubectl apply -f Deployment.yml 
deployment.apps/javaweb-deployment created
service/javasvc created
ubuntu@ip-172-31-0-245:~/Java-web-app/practice$ kubectl get pods -o wide
NAME                                 READY   STATUS    RESTARTS   AGE   IP       NODE     NOMINATED NODE   READINESS GATES
javaweb-deployment-bcc668b76-4gqxj   0/1     Pending   0          14s   <none>   <none>   <none>           <none>
javaweb-deployment-bcc668b76-pv2x7   0/1     Pending   0          14s   <none>   <none>   <none>           <none>
ubuntu@ip-172-31-0-245:~/Java-web-app/practice$ kubectl describe pod javaweb-deployment-bcc668b76-4gqxj
Name:             javaweb-deployment-bcc668b76-4gqxj
Namespace:        default
Priority:         0
Service Account:  default
Node:             i-0158322609175e14a/10.1.174.80
Start Time:       Mon, 26 Jan 2026 10:59:56 +0000
Labels:           app=java
                  pod-template-hash=bcc668b76
Annotations:      <none>
Status:           Pending
IP:               
IPs:              <none>
Controlled By:    ReplicaSet/javaweb-deployment-bcc668b76
Containers:
  javawebapp-container:
    Container ID:   
    Image:          dockeruma03/java-web-app:1
    Image ID:       
    Port:           8080/TCP
    Host Port:      0/TCP
    State:          Waiting
      Reason:       ContainerCreating
    Ready:          False
    Restart Count:  0
    Environment:    <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-qwj7w (ro)
Conditions:
  Type                        Status
  PodReadyToStartContainers   False 
  Initialized                 True 
  Ready                       False 
  ContainersReady             False 
  PodScheduled                True 
Volumes:
  kube-api-access-qwj7w:
    Type:                    Projected (a volume that contains injected data from multiple sources)
    TokenExpirationSeconds:  3607
    ConfigMapName:           kube-root-ca.crt
    Optional:                false
    DownwardAPI:             true
QoS Class:                   BestEffort
Node-Selectors:              <none>
Tolerations:                 node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                             node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:
  Type     Reason            Age   From                   Message
  ----     ------            ----  ----                   -------
  Warning  FailedScheduling  35s   default-scheduler      0/1 nodes are available: 1 node(s) had untolerated taint {CriticalAddonsOnly: }. preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.
  Normal   Scheduled         9s    default-scheduler      Successfully assigned default/javaweb-deployment-bcc668b76-4gqxj to i-0158322609175e14a
  Normal   Nominated         35s   eks-auto-mode/compute  Pod should schedule on: nodeclaim/general-purpose-ww595
  Normal   Pulling           8s    kubelet                spec.containers{javawebapp-container}: Pulling image "dockeruma03/java-web-app:1"
ubuntu@ip-172-31-0-245:~/Java-web-app/practice$ kubectl get pods -o wide
NAME                                 READY   STATUS    RESTARTS   AGE   IP            NODE                  NOMINATED NODE   READINESS GATES
javaweb-deployment-bcc668b76-4gqxj   1/1     Running   0          59s   10.1.167.97   i-0158322609175e14a   <none>           <none>
javaweb-deployment-bcc668b76-pv2x7   1/1     Running   0          59s   10.1.167.96   i-0158322609175e14a   <none>           <none>
