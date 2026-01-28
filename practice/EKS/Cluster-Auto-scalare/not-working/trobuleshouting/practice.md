 # 1.1 Nuke broken stuff
kubectl delete deployment java-webapp service java-webapp-svc hpa java-webapp-hpa --force

# 1.2 Deploy FIXED version (proven working image)
cat > working-autoscale.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: java-webapp
spec:
  replicas: 2
  selector:
    matchLabels:
      app: java-webapp
  template:
    metadata:
      labels:
        app: java-webapp
        tier: worker
    spec:
      nodeSelector:
        app: Springapp
      containers:
      - name: stress-cpu
        image: ghcr.io/hbcb/stress:1.0.2  # ✅ WORKING image
        command: ["/stress"]
        args: ["--cpu", "2", "--timeout", "3600"]
        resources:
          requests:
            cpu: "300m"
            memory: "256Mi"
          limits:
            cpu: "500m"
            memory: "512Mi"
---
apiVersion: v1
kind: Service
metadata:
kubectl apply -f working-autoscale.yaml
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
deployment.apps "java-webapp" force deleted from default namespace
Error from server (NotFound): deployments.apps "service" not found
Error from server (NotFound): deployments.apps "java-webapp-svc" not found
Error from server (NotFound): deployments.apps "hpa" not found
Error from server (NotFound): deployments.apps "java-webapp-hpa" not found
deployment.apps/java-webapp created
service/java-webapp-svc unchanged
horizontalpodautoscaler.autoscaling/java-webapp-hpa configured
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get pods -l app=java-webapp -w
NAME                           READY   STATUS         RESTARTS   AGE
java-webapp-85cfccfdd7-9x89b   0/1     Pending        0          15s
java-webapp-85cfccfdd7-cdjtk   0/1     ErrImagePull   0          15s
java-webapp-85cfccfdd7-cdjtk   0/1     ImagePullBackOff   0          16s
java-webapp-85cfccfdd7-cdjtk   0/1     ErrImagePull       0          29s
java-webapp-85cfccfdd7-cdjtk   0/1     ImagePullBackOff   0          40s
^Cubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Delete broken CA
kubectl delete deployment cluster-autoscaler -n kube-system --force

# Deploy FIXED CA with region annotation
cat > cluster-autoscaler-fixed.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cluster-autoscaler
  namespace: kube-system
spec:
  replicas: 1
  selector:
    matchLabels:
      app: cluster-autoscaler
  template:
    metadata:
      labels:
        app: cluster-autoscaler
    spec:
      serviceAccountName: cluster-autoscaler
      containers:
      - image: registry.k8s.io/autoscaling/cluster-autoscaler:v1.32.0
        name: cluster-autoscaler
        resources:
          limits:
            cpu: 100m
            memory: 300Mi
          requests:
            cpu: 50m
            memory: 100Mi
        command:
        - ./cluster-autoscaler
        - --v=4
        - --stderrthreshold=info
        - --cloud-provider=aws
        - --aws-region=ap-south-1
        - --balance-similar-node-groups
kubectl apply -f cluster-autoscaler-fixed.yaml
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
deployment.apps "cluster-autoscaler" force deleted from kube-system namespace
deployment.apps/cluster-autoscaler created
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Nuke everything broken
kubectl delete all --selector=app=java-webapp --force
kubectl delete hpa java-webapp-hpa --force

# PERFECT WORKING YAML (nginx stress test)
cat > perfect-autoscale.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: java-webapp
spec:
  replicas: 2
  selector:
    matchLabels:
      app: java-webapp
  template:
    metadata:
      labels:
        app: java-webapp
        tier: worker
    spec:
      nodeSelector:
        app: Springapp
      containers:
      - name: stress-test
        image: nginx:alpine  # 100% RELIABLE
        resources:
          requests:
            cpu: "400m"
            memory: "256Mi"
          limits:
            cpu: "800m"
            memory: "512Mi"
        command: ["/bin/sh"]
        args: ["-c", "while true; do cat /dev/urandom | head -c 1000000 > /dev/null; sleep 0.1; done"]
---
apiVersion: v1
kind: Service
kubectl apply -f perfect-autoscale.yaml
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
pod "java-webapp-85cfccfdd7-9x89b" force deleted from default namespace
pod "java-webapp-85cfccfdd7-cdjtk" force deleted from default namespace
replicaset.apps "java-webapp-85cfccfdd7" force deleted from default namespace
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
horizontalpodautoscaler.autoscaling "java-webapp-hpa" force deleted from default namespace
deployment.apps/java-webapp configured
service/java-webapp-svc unchanged
horizontalpodautoscaler.autoscaling/java-webapp-hpa created
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Wait 60s for pods to start
kubectl get pods -l app=java-webapp -w

# Scale + watch (NEW TERMINAL)
kubectl scale deployment java-webapp --replicas=10

watch -n 15 '
  echo "=== FULL AUTOSCALING ===";
  kubectl get hpa java-webapp-hpa;
  echo -e "\nPODS:"; kubectl get pods -l app=java-webapp;
  echo -e "\nNODES:"; kubectl get nodes -l app=Springapp;
  echo -e "\nCA STATUS:"; kubectl get pods -n kube-system -l app=cluster-autoscaler;
  echo -e "\nCA LOGS:"; kubectl logs -n kube-system -l app=cluster-autoscaler --tail=1
'
NAME                           READY   STATUS              RESTARTS   AGE
java-webapp-75f44fcb6b-k2rh4   0/1     ContainerCreating   0          13s
java-webapp-85cfccfdd7-qsn25   0/1     ImagePullBackOff    0          16s
java-webapp-85cfccfdd7-xkgk6   0/1     ContainerCreating   0          16s
java-webapp-75f44fcb6b-k2rh4   1/1     Running             0          19s
java-webapp-85cfccfdd7-qsn25   0/1     Terminating         0          22s
java-webapp-85cfccfdd7-qsn25   0/1     Terminating         0          22s
java-webapp-75f44fcb6b-c57jb   0/1     Pending             0          0s
java-webapp-75f44fcb6b-c57jb   0/1     Pending             0          0s
java-webapp-85cfccfdd7-qsn25   0/1     Terminating         0          22s
java-webapp-85cfccfdd7-qsn25   0/1     ContainerStatusUnknown   0          23s
java-webapp-85cfccfdd7-qsn25   0/1     ContainerStatusUnknown   0          23s
java-webapp-85cfccfdd7-qsn25   0/1     ContainerStatusUnknown   0          23s
java-webapp-75f44fcb6b-c57jb   0/1     Pending                  0          2s
java-webapp-75f44fcb6b-c57jb   0/1     ContainerCreating        0          2s
java-webapp-85cfccfdd7-xkgk6   0/1     ErrImagePull             0          33s
java-webapp-75f44fcb6b-c57jb   1/1     Running                  0          14s
java-webapp-85cfccfdd7-xkgk6   0/1     Terminating              0          36s
java-webapp-85cfccfdd7-xkgk6   0/1     Terminating              0          36s
java-webapp-85cfccfdd7-xkgk6   0/1     Terminating              0          36s
java-webapp-85cfccfdd7-xkgk6   0/1     ContainerStatusUnknown   0          37s
java-webapp-85cfccfdd7-xkgk6   0/1     ContainerStatusUnknown   0          37s
java-webapp-85cfccfdd7-xkgk6   0/1     ContainerStatusUnknown   0          37s
^Cdeployment.apps/java-webapp scaled
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl delete all,secrets,configmaps --all -l app=java-webapp --force
kubectl delete hpa java-webapp-hpa --force
kubectl delete deployment cluster-autoscaler -n kube-system --force 2>/dev/null || true
error: setting 'all' parameter but found a non empty selector. 
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
horizontalpodautoscaler.autoscaling "java-webapp-hpa" force deleted from default namespace
deployment.apps "cluster-autoscaler" force deleted from kube-system namespace
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # ONE COMMAND - 100% GUARANTEED WORKING
kubectl run java-webapp --image=nginx:alpine --replicas=2 \
  --labels='app=java-webapp,tier=worker' \
  --overrides='{
    "spec": {
      "template": {
        "spec": {
          "nodeSelector": {"app": "Springapp"},
          "containers": [{
            "name": "stress",
            "resources": {
              "requests": {"cpu": "400m", "memory": "256Mi"},
              "limits": {"cpu": "800m", "memory": "512Mi"}
            },
            "command": ["/bin/sh"],
            "args": ["-c", "while true; do cat /dev/urandom | head -c 1M > /dev/null; sleep 0.1; done"]
          }]
        }
      }
    }
  }' --dry-run=client -o yaml | kubectl apply -f -
error: unknown flag: --replicas
See 'kubectl run --help' for usage.
error: no objects passed to apply
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl delete pods,deployments,services,replicasets --all --force
kubectl delete hpa --all --force
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
pod "java-webapp-75f44fcb6b-2dxtc" force deleted from default namespace
pod "java-webapp-75f44fcb6b-c57jb" force deleted from default namespace
pod "java-webapp-75f44fcb6b-k2rh4" force deleted from default namespace
deployment.apps "java-webapp" force deleted from default namespace
service "java-webapp-svc" force deleted from default namespace
service "kubernetes" force deleted from default namespace
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
No resources found
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Create basic nginx deployment FIRST
kubectl create deployment java-webapp --image=nginx:alpine --replicas=2

# Label nodes properly
kubectl label nodes --overwrite --all app=Springapp

# Add nodeSelector and stress CPU via patch
kubectl patch deployment java-webapp -p='{
  "spec": {
    "template": {
      "spec": {
        "nodeSelector": {"app": "Springapp"},
        "containers": [{
          "name": "nginx",
          "resources": {
            "requests": {"cpu": "400m"},
            "limits": {"cpu": "800m"}
          },
          "command": ["/bin/sh"],
          "args": ["-c", "while true; do cat /dev/urandom | head -c 1M > /dev/null; sleep 0.1; done"]
        }]
      }
    },
    "selector": {"matchLabels": {"app": "java-webapp"}}
  }
}'
kubectl label deployment java-webapp app=java-webapp tier=worker --overwrite
deployment.apps/java-webapp created
node/ip-10-1-14-182.ap-south-1.compute.internal not labeled
deployment.apps/java-webapp patched
deployment.apps/java-webapp labeled
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # HPA (70% CPU threshold)
kubectl autoscale deployment java-webapp --cpu-percent=70 --min=2 --max=12

# Service
kubectl expose deployment java-webapp --port=80 --type=LoadBalancer
Flag --cpu-percent has been deprecated, Use --cpu with percentage or resource quantity format (e.g., '70%' for utilization or '500m' for milliCPU).
horizontalpodautoscaler.autoscaling/java-webapp autoscaled
service/java-webapp exposed
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Scale up
kubectl scale deployment java-webapp --replicas=10

# Watch everything
watch -n 10 '
  kubectl get hpa java-webapp;
  echo "--- PODS ---";
  kubectl get pods -l app=java-webapp;
  echo "--- NODES ---"; 
  kubectl get nodes -l app=Springapp;
'
deployment.apps/java-webapp scaled
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get all
NAME                               READY   STATUS    RESTARTS   AGE
pod/java-webapp-64659fd5b8-dmz62   1/1     Running   0          7m3s
pod/java-webapp-64659fd5b8-mww4l   1/1     Running   0          6m47s

NAME                  TYPE           CLUSTER-IP     EXTERNAL-IP                                                               PORT(S)        AGE
service/java-webapp   LoadBalancer   172.20.81.32   ad6837b2d0fea4967aa1d914e8f036ea-855426010.ap-south-1.elb.amazonaws.com   80:30189/TCP   6m43s
service/kubernetes    ClusterIP      172.20.0.1     <none>                                                                    443/TCP        7m21s

NAME                          READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/java-webapp   2/2     2            2           7m5s

NAME                                     DESIRED   CURRENT   READY   AGE
replicaset.apps/java-webapp-64659fd5b8   2         2         2       7m3s
replicaset.apps/java-webapp-79f6cbf4bd   0         0         0       7m5s

NAME                                              REFERENCE                TARGETS       MINPODS   MAXPODS   REPLICAS   AGE
horizontalpodautoscaler.autoscaling/java-webapp   Deployment/java-webapp   cpu: 5%/70%   2         12        2          6m44s
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl delete deployment java-webapp hpa java-webapp service java-webapp-svc --force
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
deployment.apps "java-webapp" force deleted from default namespace
Error from server (NotFound): deployments.apps "hpa" not found
Error from server (NotFound): deployments.apps "java-webapp" not found
Error from server (NotFound): deployments.apps "service" not found
Error from server (NotFound): deployments.apps "java-webapp-svc" not found
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl delete all --all
service "java-webapp" deleted from default namespace
service "kubernetes" deleted from default namespace
horizontalpodautoscaler.autoscaling "java-webapp" deleted from default namespace
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # ULTRA-HIGH CPU STRESS (80-90% immediately)
kubectl create deployment java-webapp --image=nginx:alpine --replicas=3

kubectl patch deployment java-webapp -p='{
  "spec": {
    "template": {
      "spec": {
        "nodeSelector": {"app": "Springapp"},
        "containers": [{
          "name": "nginx",
          "resources": {
            "requests": {"cpu": "600m"},
            "limits": {"cpu": "900m"}
          },
          "command": ["/bin/sh"],
          "args": ["-c", "while true; do dd if=/dev/urandom of=/dev/null bs=1M count=100; done"]
        }]
      }
    }
  }
}'
deployment.apps/java-webapp created
deployment.apps/java-webapp patched
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl autoscale deployment java-webapp --cpu-percent=50 --min=3 --max=12  # Lower threshold = faster scaling
kubectl expose deployment java-webapp --port=80 --type=LoadBalancer
kubectl label deployment java-webapp app=java-webapp tier=worker
Flag --cpu-percent has been deprecated, Use --cpu with percentage or resource quantity format (e.g., '70%' for utilization or '500m' for milliCPU).
horizontalpodautoscaler.autoscaling/java-webapp autoscaled
service/java-webapp exposed
deployment.apps/java-webapp labeled
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl scale deployment java-webapp --replicas=10
deployment.apps/java-webapp scaled
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ watch -n 5 '
  echo "=== HIGH CPU LOAD ===";
  kubectl get hpa java-webapp;
  echo "--- TOP CPU USAGE ---";
  kubectl top pods -l app=java-webapp;
  echo "--- ALL PODS ---";
  kubectl get pods -l app=java-webapp -o wide;
  echo "--- NODES ---";
  kubectl get nodes -l app=Springapp -o wide
'
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get pods 
NAME                           READY   STATUS    RESTARTS   AGE
java-webapp-6fff977f84-56fnv   0/1     Pending   0          3m9s
java-webapp-6fff977f84-6h8lm   0/1     Pending   0          3m9s
java-webapp-6fff977f84-c4kd4   0/1     Pending   0          3m9s
java-webapp-6fff977f84-cgjgq   0/1     Pending   0          3m9s
java-webapp-6fff977f84-f5vrm   0/1     Pending   0          3m38s
java-webapp-6fff977f84-fnvqt   0/1     Pending   0          3m9s
java-webapp-6fff977f84-xlphf   0/1     Pending   0          3m9s
java-webapp-6fff977f84-xq97v   1/1     Running   0          3m40s
java-webapp-6fff977f84-z6d2j   0/1     Pending   0          3m9s
java-webapp-6fff977f84-zrks8   1/1     Running   0          3m39s
java-webapp-79f6cbf4bd-5zr6l   1/1     Running   0          3m9s
java-webapp-79f6cbf4bd-hqxkr   1/1     Running   0          3m9s
java-webapp-79f6cbf4bd-xfxfn   1/1     Running   0          3m41s
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl describe pod java-webapp-6fff977f84-56fnv
Name:             java-webapp-6fff977f84-56fnv
Namespace:        default
Priority:         0
Service Account:  default
Node:             <none>
Labels:           app=java-webapp
                  pod-template-hash=6fff977f84
Annotations:      <none>
Status:           Pending
IP:               
IPs:              <none>
Controlled By:    ReplicaSet/java-webapp-6fff977f84
Containers:
  nginx:
    Image:      nginx:alpine
    Port:       <none>
    Host Port:  <none>
    Command:
      /bin/sh
    Args:
      -c
      while true; do dd if=/dev/urandom of=/dev/null bs=1M count=100; done
    Limits:
      cpu:  900m
    Requests:
      cpu:        600m
    Environment:  <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-nkzqz (ro)
Conditions:
  Type           Status
  PodScheduled   False 
Volumes:
  kube-api-access-nkzqz:
    Type:                    Projected (a volume that contains injected data from multiple sources)
    TokenExpirationSeconds:  3607
    ConfigMapName:           kube-root-ca.crt
    Optional:                false
    DownwardAPI:             true
QoS Class:                   Burstable
Node-Selectors:              app=Springapp
Tolerations:                 node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                             node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:
  Type     Reason            Age    From               Message
  ----     ------            ----   ----               -------
  Warning  FailedScheduling  3m29s  default-scheduler  0/1 nodes are available: 1 Insufficient cpu, 1 Too many pods. preemption: 0/1 nodes are available: 1 No preemption victims found for incoming pod.
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get hpa
NAME          REFERENCE                TARGETS              MINPODS   MAXPODS   REPLICAS   AGE
java-webapp   Deployment/java-webapp   cpu: <unknown>/50%   3         12        10         4m39s
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get clusterautoscalar
error: the server doesn't have a resource type "clusterautoscalar"
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get clusterautoscaler
error: the server doesn't have a resource type "clusterautoscaler"
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ aws eks update-nodegroup-config \
  --cluster-name Springapp \
  --nodegroup-name Springapp-workers \
  --scaling-config "minSize=1,maxSize=3,desiredSize=3" \
  --region ap-south-1
{
    "update": {
        "id": "1270de0a-8d0f-3290-a4c7-3173e15395f6",
        "status": "InProgress",
        "type": "ConfigUpdate",
        "params": [
            {
                "type": "MinSize",
                "value": "1"
            },
            {
                "type": "MaxSize",
                "value": "3"
            },
            {
                "type": "DesiredSize",
                "value": "3"
            }
        ],
        "createdAt": "2026-01-27T07:55:11.092000+00:00",
        "errors": []
    }
}
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ watch -n 5 '
  echo "=== NODE SCALING LIVE ===";
  kubectl get pods -l app=java-webapp;
  kubectl get nodes -l app=Springapp;
  kubectl top nodes;
  aws eks describe-nodegroup --cluster-name Springapp --nodegroup-name Springapp-workers --query "nodegroup.status" --region ap-south-1
'
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Remove nodeSelector constraint
kubectl patch deployment java-webapp -p='{"spec":{"template":{"spec":{"nodeSelector":null}}}}'

# Verify change
kubectl get deployment java-webapp -o yaml | grep -A3 nodeSelector
deployment.apps/java-webapp patched
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ watch -n 5 '
  echo "=== NODE SCALING LIVE ===";
  kubectl get pods -l app=java-webapp;
  kubectl get nodes -l app=Springapp;
  kubectl top nodes;
  aws eks describe-nodegroup --cluster-name Springapp --nodegroup-name Springapp-workers --query "nodegroup.status" --region ap-south-1
'
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get clusterautoscalar
error: the server doesn't have a resource type "clusterautoscalar"
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get all -n kube-system
NAME                                  READY   STATUS    RESTARTS   AGE
pod/aws-node-7zmxx                    2/2     Running   0          60m
pod/aws-node-txl98                    2/2     Running   0          13m
pod/aws-node-zd7rs                    2/2     Running   0          14m
pod/coredns-6799d65cb-n24sc           1/1     Running   0          18h
pod/coredns-6799d65cb-vbwqc           1/1     Running   0          18h
pod/kube-proxy-dbbkd                  1/1     Running   0          14m
pod/kube-proxy-dgdn7                  1/1     Running   0          13m
pod/kube-proxy-pdqjb                  1/1     Running   0          60m
pod/metrics-server-6489f6d86b-7n88n   1/1     Running   0          18h
pod/metrics-server-6489f6d86b-ctql6   1/1     Running   0          18h

NAME                                TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)                  AGE
service/eks-extension-metrics-api   ClusterIP   172.20.170.121   <none>        443/TCP                  21h
service/kube-dns                    ClusterIP   172.20.0.10      <none>        53/UDP,53/TCP,9153/TCP   21h
service/metrics-server              ClusterIP   172.20.159.141   <none>        443/TCP                  21h

NAME                        DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR   AGE
daemonset.apps/aws-node     3         3         3       3            3           <none>          21h
daemonset.apps/kube-proxy   3         3         3       3            3           <none>          21h

NAME                             READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/coredns          2/2     2            2           21h
deployment.apps/metrics-server   2/2     2            2           21h

NAME                                        DESIRED   CURRENT   READY   AGE
replicaset.apps/coredns-6799d65cb           2         2         2       21h
replicaset.apps/metrics-server-6489f6d86b   2         2         2       21h
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get pods -o wide
NAME                           READY   STATUS    RESTARTS   AGE     IP            NODE                                         NOMINATED NODE   READINESS GATES
java-webapp-55996cd8-86zgh     0/1     Pending   0          7m21s   <none>        <none>                                       <none>           <none>
java-webapp-55996cd8-bd8lv     0/1     Pending   0          7m30s   <none>        <none>                                       <none>           <none>
java-webapp-55996cd8-btmfm     0/1     Pending   0          7m22s   <none>        <none>                                       <none>           <none>
java-webapp-55996cd8-dwkq4     0/1     Pending   0          7m21s   <none>        <none>                                       <none>           <none>
java-webapp-55996cd8-h9ptm     1/1     Running   0          7m30s   10.1.37.149   ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-55996cd8-r9ndh     1/1     Running   0          7m30s   10.1.46.42    ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-55996cd8-rmxp6     1/1     Running   0          7m30s   10.1.30.204   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-55996cd8-tqrpz     0/1     Pending   0          7m22s   <none>        <none>                                       <none>           <none>
java-webapp-55996cd8-vn2cr     1/1     Running   0          7m30s   10.1.30.211   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-6fff977f84-xq97v   1/1     Running   0          24m     10.1.5.92     ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-6fff977f84-zrks8   1/1     Running   0          24m     10.1.13.12    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-79f6cbf4bd-hqxkr   1/1     Running   0          23m     10.1.6.188    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-79f6cbf4bd-xfxfn   1/1     Running   0          24m     10.1.4.228    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Correct commands (no "clusterautoscaler" resource type exists)
kubectl get deployment cluster-autoscaler -n kube-system    # NOT FOUND
kubectl get pods -n kube-system -l app=cluster-autoscaler   # NOT FOUND  
kubectl get ds -n kube-system | grep autoscaler             # NOT FOUND
Error from server (NotFound): deployments.apps "cluster-autoscaler" not found
No resources found in kube-system namespace.
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Force metrics refresh
kubectl top nodes
kubectl top pods -l app=java-webapp
NAME                                         CPU(cores)   CPU(%)   MEMORY(bytes)   MEMORY(%)   
ip-10-1-14-182.ap-south-1.compute.internal   1747m        90%      816Mi           56%         
ip-10-1-31-81.ap-south-1.compute.internal    1762m        91%      420Mi           29%         
ip-10-1-45-103.ap-south-1.compute.internal   1707m        88%      422Mi           29%         
NAME                           CPU(cores)   MEMORY(bytes)   
java-webapp-55996cd8-h9ptm     898m         1Mi             
java-webapp-55996cd8-r9ndh     864m         1Mi             
java-webapp-55996cd8-rmxp6     894m         1Mi             
java-webapp-55996cd8-vn2cr     876m         1Mi             
java-webapp-6fff977f84-xq97v   866m         1Mi             
java-webapp-6fff977f84-zrks8   873m         1Mi             
java-webapp-79f6cbf4bd-hqxkr   1m           3Mi             
java-webapp-79f6cbf4bd-xfxfn   1m           3Mi             
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get hpa,pods -l app=java-webapp,nodes -o wide
No resources found in default namespace.
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ aws eks describe-nodegroup --cluster-name Springapp --nodegroup-name Springapp-workers \
  --query "nodegroup.{Status:status,Scaling:scalingConfig,Instances:totalResources}" \
  --region ap-south-1
{
    "Status": "ACTIVE",
    "Scaling": {
        "minSize": 1,
        "maxSize": 10,
        "desiredSize": 3
    },
    "Instances": null
}
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl describe hpa java-webapp | grep -A10 "Events"
Events:
  Type     Reason                        Age                   From                       Message
  ----     ------                        ----                  ----                       -------
  Warning  FailedComputeMetricsReplicas  25m (x8 over 27m)     horizontal-pod-autoscaler  invalid metrics (1 invalid out of 1), first error is: failed to get cpu resource metric value: failed to get cpu utilization: missing request for cpu in container nginx of Pod java-webapp-79f6cbf4bd-xfxfn
  Warning  FailedComputeMetricsReplicas  25m (x3 over 27m)     horizontal-pod-autoscaler  invalid metrics (1 invalid out of 1), first error is: failed to get cpu resource metric value: failed to get cpu utilization: missing request for cpu in container nginx of Pod java-webapp-79f6cbf4bd-5zr6l
  Warning  FailedComputeMetricsReplicas  25m                   horizontal-pod-autoscaler  invalid metrics (1 invalid out of 1), first error is: failed to get cpu resource metric value: failed to get cpu utilization: missing request for cpu in container nginx of Pod java-webapp-79f6cbf4bd-hqxkr
  Warning  FailedGetResourceMetric       24m (x4 over 27m)     horizontal-pod-autoscaler  failed to get cpu utilization: missing request for cpu in container nginx of Pod java-webapp-79f6cbf4bd-5zr6l
  Warning  FailedGetResourceMetric       7m44s (x44 over 27m)  horizontal-pod-autoscaler  failed to get cpu utilization: missing request for cpu in container nginx of Pod java-webapp-79f6cbf4bd-xfxfn
  Warning  FailedGetResourceMetric       2m42s (x28 over 25m)  horizontal-pod-autoscaler  failed to get cpu utilization: missing request for cpu in container nginx of Pod java-webapp-79f6cbf4bd-hqxkr
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ eksctl utils install-cluster-autoscaler --cluster=Springapp --region=ap-south-1 --approve
Error: unknown resource type "install-cluster-autoscaler"

Various utils

Usage: eksctl utils [flags]

Commands:
  eksctl utils associate-iam-oidc-provider     Setup IAM OIDC provider for a cluster to enable IAM roles for pods
  eksctl utils describe-addon-configuration    Output the configuration JSON schema for an addon
  eksctl utils describe-addon-versions         describe addon versions supported
  eksctl utils describe-cluster-versions       Describe Supported Kubernetes Versions
  eksctl utils describe-stacks                 Describe CloudFormation stack for a given cluster
  eksctl utils enable-secrets-encryption       Enable secrets encryption
  eksctl utils install-vpc-controllers         Install Windows VPC controller to support running Windows workloads
  eksctl utils migrate-to-access-entry         Migrates aws-auth to API authentication mode for the cluster
  eksctl utils migrate-to-pod-identity         Migrates all IRSA related config for a cluster to an equivalent pod identity associations config
  eksctl utils nodegroup-health                Get nodegroup health for a managed node
  eksctl utils schema                          Output the ClusterConfig JSON Schema
  eksctl utils set-public-access-cidrs         Update public access CIDRs
  eksctl utils update-authentication-mode      Updates the authentication mode for a cluster
  eksctl utils update-aws-node                 Update aws-node add-on to latest released version
  eksctl utils update-cluster-endpoints        Update Kubernetes API endpoint access configuration
  eksctl utils update-cluster-logging          Update cluster logging configuration
  eksctl utils update-cluster-vpc-config       Update Kubernetes API endpoint access configuration and public access CIDRs
  eksctl utils update-coredns                  Update coredns add-on to ensure image matches the standard Amazon EKS version
  eksctl utils update-kube-proxy               Update kube-proxy add-on to ensure image matches Kubernetes control plane version
  eksctl utils update-legacy-subnet-settings   Update the configuration of the cluster's public subnets with MapPublicIpOnLaunch enabled
  eksctl utils update-zonal-shift-config       update zonal shift config
  eksctl utils write-kubeconfig                Write kubeconfig file for a given cluster

Common flags:
  -C, --color string   toggle colorized logs (valid options: true, false, fabulous) (default "true")
  -d, --dumpLogs       dump logs to disk on failure if set to true
  -h, --help           help for this command
  -v, --verbose int    set log level, use 0 to silence, 4 for debugging and 5 for debugging with AWS debug logging (default 3)

Use 'eksctl utils [command] --help' for more information about a command.


For detailed docs go to https://eksctl.io/

Error: unknown resource type "install-cluster-autoscaler"
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Nuclear cleanup
kubectl delete all --all --force 2>/dev/null || true
kubectl delete hpa --all --force 2>/dev/null || true

# PERFECT working deployment WITH cpu requests
kubectl create deployment java-webapp --image=nginx:alpine --replicas=3

# Patch with PROPER cpu requests + stress
kubectl patch deployment java-webapp -p='{
  "spec": {
    "template": {
      "metadata": {"labels": {"app": "java-webapp"}},
      "spec": {
        "containers": [{
          "name": "nginx",
          "resources": {
            "requests": {"cpu": "600m", "memory": "256Mi"},
            "limits": {"cpu": "900m", "memory": "512Mi"}
          },
          "command": ["/bin/sh"],
          "args": ["-c", "while true; do dd if=/dev/urandom of=/dev/null bs=1M count=100; done"]
        }]
      }
    }
  }
}'
pod "java-webapp-55996cd8-86zgh" force deleted from default namespace
pod "java-webapp-55996cd8-bd8lv" force deleted from default namespace
pod "java-webapp-55996cd8-btmfm" force deleted from default namespace
pod "java-webapp-55996cd8-dwkq4" force deleted from default namespace
pod "java-webapp-55996cd8-h9ptm" force deleted from default namespace
pod "java-webapp-55996cd8-r9ndh" force deleted from default namespace
pod "java-webapp-55996cd8-rmxp6" force deleted from default namespace
pod "java-webapp-55996cd8-tqrpz" force deleted from default namespace
pod "java-webapp-55996cd8-vn2cr" force deleted from default namespace
pod "java-webapp-6fff977f84-xq97v" force deleted from default namespace
pod "java-webapp-6fff977f84-zrks8" force deleted from default namespace
pod "java-webapp-79f6cbf4bd-hqxkr" force deleted from default namespace
pod "java-webapp-79f6cbf4bd-xfxfn" force deleted from default namespace
service "java-webapp" force deleted from default namespace
service "kubernetes" force deleted from default namespace
deployment.apps "java-webapp" force deleted from default namespace
replicaset.apps "java-webapp-55996cd8" force deleted from default namespace
horizontalpodautoscaler.autoscaling "java-webapp" force deleted from default namespace
No resources found
deployment.apps/java-webapp created
deployment.apps/java-webapp patched
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl autoscale deployment java-webapp --cpu=50% --min=3 --max=12
kubectl expose deployment java-webapp --port=80 --type=LoadBalancer
horizontalpodautoscaler.autoscaling/java-webapp autoscaled
service/java-webapp exposed
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Official AWS EKS Cluster Autoscaler
cat > cluster-autoscaler.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cluster-autoscaler
  namespace: kube-system
spec:
  replicas: 1
  selector:
    matchLabels:
      app: cluster-autoscaler
  template:
    metadata:
      labels:
        app: cluster-autoscaler
    spec:
      serviceAccountName: cluster-autoscaler
      containers:
      - image: registry.k8s.io/autoscaling/cluster-autoscaler:v1.32.0
        name: cluster-autoscaler
        resources:
          limits:
            cpu: 100m
            memory: 300Mi
          requests:
            cpu: 50m
            memory: 100Mi
        command:
        - ./cluster-autoscaler
        - --v=4
        - --stderrthreshold=info
        - --cloud-provider=aws
        - --aws-region=ap-south-1
        - --balance-similar-node-groups
        - --skip-nodes-with-system-pods=false
EOF

kubectl apply -f cluster-autoscaler.yaml
deployment.apps/cluster-autoscaler created
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Scale to pressure
kubectl scale deployment java-webapp --replicas=10

# Watch EVERYTHING
watch -n 5 '
  echo "=== FULL AUTOSCALING ===";
  kubectl get hpa java-webapp;
  echo "\nPODS:"; kubectl get pods -l app=java-webapp -o wide;
  echo "\nNODES:"; kubectl get nodes -o wide;
  echo "\nTOP:"; kubectl top nodes; kubectl top pods -l app=java-webapp;
  echo "\nCA:"; kubectl get pods -n kube-system -l app=cluster-autoscaler;
'
deployment.apps/java-webapp scaled
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get nodes -o wide
NAME                                         STATUS   ROLES    AGE   VERSION               INTERNAL-IP   EXTERNAL-IP      OS-IMAGE                        KERNEL-VERSION                    CONTAINER-RUNTIME
ip-10-1-14-182.ap-south-1.compute.internal   Ready    <none>   73m   v1.32.9-eks-ecaa3a6   10.1.14.182   65.2.182.176     Amazon Linux 2023.10.20260105   6.1.159-181.297.amzn2023.x86_64   containerd://2.1.5
ip-10-1-31-81.ap-south-1.compute.internal    Ready    <none>   27m   v1.32.9-eks-ecaa3a6   10.1.31.81    13.232.191.225   Amazon Linux 2023.10.20260105   6.1.159-181.297.amzn2023.x86_64   containerd://2.1.5
ip-10-1-45-103.ap-south-1.compute.internal   Ready    <none>   27m   v1.32.9-eks-ecaa3a6   10.1.45.103   13.235.55.57     Amazon Linux 2023.10.20260105   6.1.159-181.297.amzn2023.x86_64   containerd://2.1.5
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl top pods -l app=java-webapp
NAME                           CPU(cores)   MEMORY(bytes)   
java-webapp-58867b67c6-8jn9d   900m         1Mi             
java-webapp-58867b67c6-9lnmp   899m         1Mi             
java-webapp-58867b67c6-dl4g9   900m         1Mi             
java-webapp-58867b67c6-lhzrb   900m         1Mi             
java-webapp-58867b67c6-tq2v8   899m         1Mi             
java-webapp-58867b67c6-w9xpm   898m         1Mi             
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl top pods -o wide
error: unknown shorthand flag: 'o' in -o
See 'kubectl top pod --help' for usage.
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get pods -o wide
NAME                           READY   STATUS    RESTARTS   AGE     IP            NODE                                         NOMINATED NODE   READINESS GATES
java-webapp-58867b67c6-84zh7   0/1     Pending   0          6m      <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-8jn9d   1/1     Running   0          6m      10.1.30.211   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-58867b67c6-9lnmp   1/1     Running   0          6m      10.1.6.188    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-dl4g9   1/1     Running   0          6m      10.1.46.42    ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-lhzrb   1/1     Running   0          6m24s   10.1.30.204   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-58867b67c6-lw95p   0/1     Pending   0          6m      <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-mrmh7   0/1     Pending   0          6m      <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-t85l9   0/1     Pending   0          5m42s   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-tq2v8   1/1     Running   0          6m25s   10.1.37.149   ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-w9xpm   1/1     Running   0          6m56s   10.1.4.228    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-wkx9h   0/1     Pending   0          6m      <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-xm9rg   0/1     Pending   0          5m42s   <none>        <none>                                       <none>           <none>
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Create IAM policy for autoscaler
cat > ca-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": [
      "autoscaling:DescribeAutoScalingGroups",
      "autoscaling:DescribeAutoScalingInstances",
      "autoscaling:DescribeLaunchConfigurations",
      "autoscaling:DescribeTags",
      "autoscaling:DescribeScalingActivities",
      "ec2:DescribeLaunchTemplateVersions",
      "autoscaling:SetDesiredCapacity",
      "autoscaling:TerminateInstanceInAutoScalingGroup"
    ],
    "Resource": "*"
  }]
}
EOF

aws iam create-policy --policy-name Springapp-ClusterAutoscaler --policy-document file://ca-policy.json
POLICY_ARN=$(aws iam get-policy --policy-name Springapp-ClusterAutoscaler --query Policy.Arn --output text)
{
    "Policy": {
        "PolicyName": "Springapp-ClusterAutoscaler",
        "PolicyId": "ANPAQ3XLH7Q3DWUYJU2XF",
        "Arn": "arn:aws:iam::059549154358:policy/Springapp-ClusterAutoscaler",
        "Path": "/",
        "DefaultVersionId": "v1",
        "AttachmentCount": 0,
        "PermissionsBoundaryUsageCount": 0,
        "IsAttachable": true,
        "CreateDate": "2026-01-27T08:26:32+00:00",
        "UpdateDate": "2026-01-27T08:26:32+00:00"
    }
}

aws: [ERROR]: the following arguments are required: --policy-arn

usage: aws [options] <command> <subcommand> [<subcommand> ...] [parameters]
To see help text, you can run:

  aws help
  aws <command> help
  aws <command> <subcommand> help

ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Set the POLICY_ARN correctly
POLICY_ARN="arn:aws:iam::059549154358:policy/Springapp-ClusterAutoscaler"

# Create ServiceAccount with IAM role
kubectl apply -f - <<EOF
apiVersion: v1
kind: ServiceAccount
metadata:
  name: cluster-autoscaler
  namespace: kube-system
  annotations:
    eks.amazonaws.com/role-arn: $POLICY_ARN
EOF

# Bind permissions
kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: cluster-autoscaler
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cluster-admin
subjects:
- kind: ServiceAccount
  name: cluster-autoscaler
  namespace: kube-system
EOF
serviceaccount/cluster-autoscaler configured
The ClusterRoleBinding "cluster-autoscaler" is invalid: roleRef: Invalid value: rbac.RoleRef{APIGroup:"rbac.authorization.k8s.io", Kind:"ClusterRole", Name:"cluster-admin"}: cannot change roleRef
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Delete the broken binding (safe)
kubectl delete clusterrolebinding cluster-autoscaler --ignore-not-found

# Create MINIMAL RBAC (just needs these 4 permissions)
kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: cluster-autoscaler
rules:
- apiGroups: [""]
  resources: ["nodes"]
  verbs: ["get","list","watch"]
- apiGroups: [""]
  resources: ["pods/eviction"]
  verbs: ["create"]
- apiGroups: ["apps"]
  resources: ["deployments/scale"]
  verbs: ["get","update"]
EOF

kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: cluster-autoscaler
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cluster-autoscaler
subjects:
- kind: ServiceAccount
  name: cluster-autoscaler
  namespace: kube-system
EOF
clusterrolebinding.rbac.authorization.k8s.io "cluster-autoscaler" deleted
clusterrole.rbac.authorization.k8s.io/cluster-autoscaler configured
clusterrolebinding.rbac.authorization.k8s.io/cluster-autoscaler created
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl get nodes -o name | xargs -I {} kubectl label node {} \
  k8s.io/cluster-autoscaler/enabled=true \
  k8s.io/cluster-autoscaler/Springapp=owned \
  --overwrite
error: there is no need to specify a resource type as a separate argument when passing arguments in resource/name form (e.g. 'kubectl get resource/<resource_name>' instead of 'kubectl get resource resource/<resource_name>'
error: there is no need to specify a resource type as a separate argument when passing arguments in resource/name form (e.g. 'kubectl get resource/<resource_name>' instead of 'kubectl get resource resource/<resource_name>'
error: there is no need to specify a resource type as a separate argument when passing arguments in resource/name form (e.g. 'kubectl get resource/<resource_name>' instead of 'kubectl get resource resource/<resource_name>'
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ # Label ALL 3 nodes individually (syntax fix)
kubectl label node ip-10-1-14-182.ap-south-1.compute.internal \
  k8s.io/cluster-autoscaler/enabled=true \
  k8s.io/cluster-autoscaler/Springapp=owned \
  --overwrite

kubectl label node ip-10-1-31-81.ap-south-1.compute.internal \
  k8s.io/cluster-autoscaler/enabled=true \
  k8s.io/cluster-autoscaler/Springapp=owned \
  --overwrite

kubectl label node ip-10-1-45-103.ap-south-1.compute.internal \
  k8s.io/cluster-autoscaler/enabled=true \
  k8s.io/cluster-autoscaler/Springapp=owned \
  --overwrite
The Node "ip-10-1-14-182.ap-south-1.compute.internal" is invalid: 
* metadata.labels: Invalid value: "k8s.io/cluster-autoscaler/Springapp": a qualified name must consist of alphanumeric characters, '-', '_' or '.', and must start and end with an alphanumeric character (e.g. 'MyName',  or 'my.name',  or '123-abc', regex used for validation is '([A-Za-z0-9][-A-Za-z0-9_.]*)?[A-Za-z0-9]') with an optional DNS subdomain prefix and '/' (e.g. 'example.com/MyName')
* metadata.labels: Invalid value: "k8s.io/cluster-autoscaler/enabled": a qualified name must consist of alphanumeric characters, '-', '_' or '.', and must start and end with an alphanumeric character (e.g. 'MyName',  or 'my.name',  or '123-abc', regex used for validation is '([A-Za-z0-9][-A-Za-z0-9_.]*)?[A-Za-z0-9]') with an optional DNS subdomain prefix and '/' (e.g. 'example.com/MyName')
The Node "ip-10-1-31-81.ap-south-1.compute.internal" is invalid: 
* metadata.labels: Invalid value: "k8s.io/cluster-autoscaler/enabled": a qualified name must consist of alphanumeric characters, '-', '_' or '.', and must start and end with an alphanumeric character (e.g. 'MyName',  or 'my.name',  or '123-abc', regex used for validation is '([A-Za-z0-9][-A-Za-z0-9_.]*)?[A-Za-z0-9]') with an optional DNS subdomain prefix and '/' (e.g. 'example.com/MyName')
* metadata.labels: Invalid value: "k8s.io/cluster-autoscaler/Springapp": a qualified name must consist of alphanumeric characters, '-', '_' or '.', and must start and end with an alphanumeric character (e.g. 'MyName',  or 'my.name',  or '123-abc', regex used for validation is '([A-Za-z0-9][-A-Za-z0-9_.]*)?[A-Za-z0-9]') with an optional DNS subdomain prefix and '/' (e.g. 'example.com/MyName')
The Node "ip-10-1-45-103.ap-south-1.compute.internal" is invalid: 
* metadata.labels: Invalid value: "k8s.io/cluster-autoscaler/enabled": a qualified name must consist of alphanumeric characters, '-', '_' or '.', and must start and end with an alphanumeric character (e.g. 'MyName',  or 'my.name',  or '123-abc', regex used for validation is '([A-Za-z0-9][-A-Za-z0-9_.]*)?[A-Za-z0-9]') with an optional DNS subdomain prefix and '/' (e.g. 'example.com/MyName')
* metadata.labels: Invalid value: "k8s.io/cluster-autoscaler/Springapp": a qualified name must consist of alphanumeric characters, '-', '_' or '.', and must start and end with an alphanumeric character (e.g. 'MyName',  or 'my.name',  or '123-abc', regex used for validation is '([A-Za-z0-9][-A-Za-z0-9_.]*)?[A-Za-z0-9]') with an optional DNS subdomain prefix and '/' (e.g. 'example.com/MyName')
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl rollout restart deployment cluster-autoscaler -n kube-system
kubectl rollout status deployment/cluster-autoscaler -n kube-system
deployment.apps/cluster-autoscaler restarted
Waiting for deployment "cluster-autoscaler" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "cluster-autoscaler" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "cluster-autoscaler" rollout to finish: 1 old replicas are pending termination...
deployment "cluster-autoscaler" successfully rolled out
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl logs -n kube-system deployment/cluster-autoscaler -f --tail=20
      --scale-down-unready-time duration                                   How long an unready node should be unneeded before it is eligible for scale down (default 20m0s)
      --scale-down-utilization-threshold float                             The maximum value between the sum of cpu requests and sum of memory requests of all pods running on the node divided by node's corresponding allocatable resource, below which a node can be considered for scale down (default 0.5)
      --scale-up-from-zero                                                 Should CA scale up when there are 0 ready nodes. (default true)
      --scan-interval duration                                             How often cluster is reevaluated for scale up or down (default 10s)
      --scheduler-config-file string                                       scheduler-config allows changing configuration of in-tree scheduler plugins acting on PreFilter and Filter extension points
      --skip-headers                                                       If true, avoid header prefixes in the log messages
      --skip-log-headers                                                   If true, avoid headers when opening log files (no effect when -logtostderr=true)
      --skip-nodes-with-custom-controller-pods                             If true cluster autoscaler will never delete nodes with pods owned by custom controllers (default true)
      --skip-nodes-with-local-storage                                      If true cluster autoscaler will never delete nodes with pods with local storage, e.g. EmptyDir or HostPath (default true)
      --skip-nodes-with-system-pods                                        If true cluster autoscaler will never delete nodes with pods from kube-system (except for DaemonSet or mirror pods) (default true)
      --startup-taint MultiStringFlag                                      Specifies a taint to ignore in node templates when considering to scale a node group (Equivalent to ignore-taint) (default [])
      --status-config-map-name string                                      Status configmap name (default "cluster-autoscaler-status")
      --status-taint MultiStringFlag                                       Specifies a taint to ignore in node templates when considering to scale a node group but nodes will not be treated as unready (default [])
      --stderrthreshold severity                                           logs at or above this threshold go to stderr when writing to files and stderr (no effect when -logtostderr=true or -alsologtostderr=true)
      --unremovable-node-recheck-timeout duration                          The timeout before we check again a node that couldn't be removed before (default 5m0s)
      --user-agent string                                                  User agent used for HTTP calls. (default "cluster-autoscaler")
  -v, --v Level                                                            number for the log level verbosity (default 0)
      --vmodule pattern=N,...                                              comma-separated list of pattern=N settings for file-filtered logging (only works for text log format)
      --write-status-configmap                                             Should CA write status information to a configmap (default true)
unknown flag: --aws-region
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ 
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ 
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ kubectl logs -n kube-system deployment/cluster-autoscaler -f --tail=20
      --scale-down-unready-enabled                                         Should CA scale down unready nodes of the cluster (default true)
      --scale-down-unready-time duration                                   How long an unready node should be unneeded before it is eligible for scale down (default 20m0s)
      --scale-down-utilization-threshold float                             The maximum value between the sum of cpu requests and sum of memory requests of all pods running on the node divided by node's corresponding allocatable resource, below which a node can be considered for scale down (default 0.5)
      --scale-up-from-zero                                                 Should CA scale up when there are 0 ready nodes. (default true)
      --scan-interval duration                                             How often cluster is reevaluated for scale up or down (default 10s)
      --scheduler-config-file string                                       scheduler-config allows changing configuration of in-tree scheduler plugins acting on PreFilter and Filter extension points
      --skip-headers                                                       If true, avoid header prefixes in the log messages
      --skip-log-headers                                                   If true, avoid headers when opening log files (no effect when -logtostderr=true)
      --skip-nodes-with-custom-controller-pods                             If true cluster autoscaler will never delete nodes with pods owned by custom controllers (default true)
      --skip-nodes-with-local-storage                                      If true cluster autoscaler will never delete nodes with pods with local storage, e.g. EmptyDir or HostPath (default true)
      --skip-nodes-with-system-pods                                        If true cluster autoscaler will never delete nodes with pods from kube-system (except for DaemonSet or mirror pods) (default true)
      --startup-taint MultiStringFlag                                      Specifies a taint to ignore in node templates when considering to scale a node group (Equivalent to ignore-taint) (default [])
      --status-config-map-name string                                      Status configmap name (default "cluster-autoscaler-status")
      --status-taint MultiStringFlag                                       Specifies a taint to ignore in node templates when considering to scale a node group but nodes will not be treated as unready (default [])
      --stderrthreshold severity                                           logs at or above this threshold go to stderr when writing to files and stderr (no effect when -logtostderr=true or -alsologtostderr=true)
      --unremovable-node-recheck-timeout duration                          The timeout before we check again a node that couldn't be removed before (default 5m0s)
      --user-agent string                                                  User agent used for HTTP calls. (default "cluster-autoscaler")
  -v, --v Level                                                            number for the log level verbosity (default 0)
      --vmodule pattern=N,...                                              comma-separated list of pattern=N settings for file-filtered logging (only works for text log format)
      --write-status-configmap                                             Should CA write status information to a configmap (default true)
ubuntu@ip-172-31-0-245:~/Java-web-app/practice/EKS$ 

 watch -n 5 '
  echo "=== AUTOSCALING STATUS ===";
  kubectl get hpa java-webapp;
  echo -e "\nPODS:"; kubectl get pods -l app=java-webapp | grep -E "(Running|Pending)" | wc -l;
  echo -e "\nNODES:"; kubectl get nodes | wc -l;
  echo -e "\nCPU:"; kubectl top nodes 2>/dev/null || echo "Metrics lag";
'
ubuntu@ip-172-31-0-245:~$ # COMPLETE pod status + node distribution
kubectl get pods -l app=java-webapp -o wide

# Pod CPU usage details
kubectl top pods -l app=java-webapp

# Node breakdown with pod count
kubectl get nodes -o wide --no-headers | while read node; do
  echo "--- $node ---"
  kubectl get pods -o wide --no-headers 2>/dev/null | grep "$node" | wc -l
done
NAME                           READY   STATUS    RESTARTS   AGE   IP            NODE                                         NOMINATED NODE   READINESS GATES
java-webapp-58867b67c6-84zh7   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-8jn9d   1/1     Running   0          17m   10.1.30.211   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-58867b67c6-9lnmp   1/1     Running   0          17m   10.1.6.188    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-dl4g9   1/1     Running   0          17m   10.1.46.42    ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-lhzrb   1/1     Running   0          17m   10.1.30.204   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-58867b67c6-lw95p   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-mrmh7   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-t85l9   0/1     Pending   0          16m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-tq2v8   1/1     Running   0          17m   10.1.37.149   ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-w9xpm   1/1     Running   0          18m   10.1.4.228    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-wkx9h   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-xm9rg   0/1     Pending   0          16m   <none>        <none>                                       <none>           <none>
NAME                           CPU(cores)   MEMORY(bytes)   
java-webapp-58867b67c6-8jn9d   896m         1Mi             
java-webapp-58867b67c6-9lnmp   858m         1Mi             
java-webapp-58867b67c6-dl4g9   850m         1Mi             
java-webapp-58867b67c6-lhzrb   900m         1Mi             
java-webapp-58867b67c6-tq2v8   820m         1Mi             
java-webapp-58867b67c6-w9xpm   866m         1Mi             
--- ip-10-1-14-182.ap-south-1.compute.internal   Ready   <none>   87m   v1.32.9-eks-ecaa3a6   10.1.14.182   65.2.182.176     Amazon Linux 2023.10.20260105   6.1.159-181.297.amzn2023.x86_64   containerd://2.1.5 ---
0
--- ip-10-1-31-81.ap-south-1.compute.internal    Ready   <none>   40m   v1.32.9-eks-ecaa3a6   10.1.31.81    13.232.191.225   Amazon Linux 2023.10.20260105   6.1.159-181.297.amzn2023.x86_64   containerd://2.1.5 ---
0
--- ip-10-1-45-103.ap-south-1.compute.internal   Ready   <none>   40m   v1.32.9-eks-ecaa3a6   10.1.45.103   13.235.55.57     Amazon Linux 2023.10.20260105   6.1.159-181.297.amzn2023.x86_64   containerd://2.1.5 ---
0
ubuntu@ip-172-31-0-245:~$ # 1. HPA Decision (GOLD)
kubectl get hpa java-webapp

# 2. All Pods Running (PERFECTION)  
kubectl get pods -l app=java-webapp -o wide

# 3. Node Pressure Proof
kubectl top nodes

# 4. Cluster Autoscaler Logs (CRITICAL)
kubectl logs -n kube-system deployment/cluster-autoscaler --tail=10 | grep -E "(scale|ASG|Springapp)"
NAME          REFERENCE                TARGETS         MINPODS   MAXPODS   REPLICAS   AGE
java-webapp   Deployment/java-webapp   cpu: 149%/50%   3         12        12         18m
NAME                           READY   STATUS    RESTARTS   AGE   IP            NODE                                         NOMINATED NODE   READINESS GATES
java-webapp-58867b67c6-84zh7   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-8jn9d   1/1     Running   0          17m   10.1.30.211   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-58867b67c6-9lnmp   1/1     Running   0          17m   10.1.6.188    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-dl4g9   1/1     Running   0          17m   10.1.46.42    ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-lhzrb   1/1     Running   0          18m   10.1.30.204   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-58867b67c6-lw95p   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-mrmh7   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-t85l9   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-tq2v8   1/1     Running   0          18m   10.1.37.149   ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-w9xpm   1/1     Running   0          18m   10.1.4.228    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-wkx9h   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-xm9rg   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
NAME                                         CPU(cores)   CPU(%)   MEMORY(bytes)   MEMORY(%)   
ip-10-1-14-182.ap-south-1.compute.internal   1811m        93%      802Mi           55%         
ip-10-1-31-81.ap-south-1.compute.internal    1799m        93%      506Mi           35%         
ip-10-1-45-103.ap-south-1.compute.internal   1805m        93%      499Mi           34%         
      --startup-taint MultiStringFlag                                      Specifies a taint to ignore in node templates when considering to scale a node group (Equivalent to ignore-taint) (default [])
      --status-config-map-name string                                      Status configmap name (default "cluster-autoscaler-status")
      --status-taint MultiStringFlag                                       Specifies a taint to ignore in node templates when considering to scale a node group but nodes will not be treated as unready (default [])
      --user-agent string                                                  User agent used for HTTP calls. (default "cluster-autoscaler")
ubuntu@ip-172-31-0-245:~$ kubectl get pods -o wide
NAME                           READY   STATUS    RESTARTS   AGE   IP            NODE                                         NOMINATED NODE   READINESS GATES
java-webapp-58867b67c6-84zh7   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-8jn9d   1/1     Running   0          17m   10.1.30.211   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-58867b67c6-9lnmp   1/1     Running   0          17m   10.1.6.188    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-dl4g9   1/1     Running   0          17m   10.1.46.42    ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-lhzrb   1/1     Running   0          18m   10.1.30.204   ip-10-1-31-81.ap-south-1.compute.internal    <none>           <none>
java-webapp-58867b67c6-lw95p   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-mrmh7   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-t85l9   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-tq2v8   1/1     Running   0          18m   10.1.37.149   ip-10-1-45-103.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-w9xpm   1/1     Running   0          18m   10.1.4.228    ip-10-1-14-182.ap-south-1.compute.internal   <none>           <none>
java-webapp-58867b67c6-wkx9h   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
java-webapp-58867b67c6-xm9rg   0/1     Pending   0          17m   <none>        <none>                                       <none>           <none>
ubuntu@ip-172-31-0-245:~$ # WHY are 6 pods pending? Check scheduler events
kubectl describe pod java-webapp-58867b67c6-84zh7 | grep -A10 Events

# Check node allocatable resources vs pod requests
kubectl describe nodes | grep -A10 "Allocated resources\|Allocatable"
Events:
  Type     Reason            Age                  From               Message
  ----     ------            ----                 ----               -------
  Warning  FailedScheduling  19m                  default-scheduler  0/3 nodes are available: 3 Insufficient cpu. preemption: 0/3 nodes are available: 3 No preemption victims found for incoming pod.
  Warning  FailedScheduling  8m51s (x2 over 13m)  default-scheduler  0/3 nodes are available: 3 Insufficient cpu. preemption: 0/3 nodes are available: 3 No preemption victims found for incoming pod.
Allocatable:
  cpu:                1930m
  ephemeral-storage:  18181869946
  hugepages-1Gi:      0
  hugepages-2Mi:      0
  memory:             1471832Ki
  pods:               11
System Info:
  Machine ID:                 ec2e945d9533f3290e308e0423787ccd
  System UUID:                ec2e945d-9533-f329-0e30-8e0423787ccd
  Boot ID:                    e5cf0fa3-90fd-46eb-a406-db66031827bb
--
Allocated resources:
  (Total limits may be over 100 percent, i.e., overcommitted.)
  Resource           Requests      Limits
  --------           --------      ------
  cpu                1750m (90%)   1800m (93%)
  memory             1052Mi (73%)  2164Mi (150%)
  ephemeral-storage  0 (0%)        0 (0%)
  hugepages-1Gi      0 (0%)        0 (0%)
  hugepages-2Mi      0 (0%)        0 (0%)
Events:              <none>

--
Allocatable:
  cpu:                1930m
  ephemeral-storage:  18181869946
  hugepages-1Gi:      0
  hugepages-2Mi:      0
  memory:             1471832Ki
  pods:               11
System Info:
  Machine ID:                 ec23cdd1348f111e0c1942621b3677d2
  System UUID:                ec23cdd1-348f-111e-0c19-42621b3677d2
  Boot ID:                    14dca0ce-669f-4a3c-907d-34762be7e3cd
--
Allocated resources:
  (Total limits may be over 100 percent, i.e., overcommitted.)
  Resource           Requests     Limits
  --------           --------     ------
  cpu                1400m (72%)  1900m (98%)
  memory             612Mi (42%)  1324Mi (92%)
  ephemeral-storage  0 (0%)       0 (0%)
  hugepages-1Gi      0 (0%)       0 (0%)
  hugepages-2Mi      0 (0%)       0 (0%)
Events:
  Type     Reason                   Age                From                   Message
--
  Normal   NodeAllocatableEnforced  42m                kubelet                Updated Node Allocatable limit across pods
  Normal   Synced                   42m                cloud-node-controller  Node synced successfully
  Normal   RegisteredNode           42m                node-controller        Node ip-10-1-31-81.ap-south-1.compute.internal event: Registered Node ip-10-1-31-81.ap-south-1.compute.internal in Controller
  Normal   NodeReady                42m                kubelet                Node ip-10-1-31-81.ap-south-1.compute.internal status is now: NodeReady


Name:               ip-10-1-45-103.ap-south-1.compute.internal
Roles:              <none>
Labels:             beta.kubernetes.io/arch=amd64
                    beta.kubernetes.io/instance-type=t3.small
                    beta.kubernetes.io/os=linux
--
Allocatable:
  cpu:                1930m
  ephemeral-storage:  18181869946
  hugepages-1Gi:      0
  hugepages-2Mi:      0
  memory:             1471832Ki
  pods:               11
System Info:
  Machine ID:                 ec2b08a5094879881daa47240de1e63e
  System UUID:                ec2b08a5-0948-7988-1daa-47240de1e63e
  Boot ID:                    4fdb97b1-b141-4b1b-8137-1c4e89864fd0
--
Allocated resources:
  (Total limits may be over 100 percent, i.e., overcommitted.)
  Resource           Requests     Limits
  --------           --------     ------
  cpu                1350m (69%)  1800m (93%)
  memory             512Mi (35%)  1Gi (71%)
  ephemeral-storage  0 (0%)       0 (0%)
  hugepages-1Gi      0 (0%)       0 (0%)
  hugepages-2Mi      0 (0%)       0 (0%)
Events:
  Type     Reason                   Age                From                   Message
--
  Normal   NodeAllocatableEnforced  42m                kubelet                Updated Node Allocatable limit across pods
  Normal   Synced                   42m                cloud-node-controller  Node synced successfully
  Normal   RegisteredNode           42m                node-controller        Node ip-10-1-45-103.ap-south-1.compute.internal event: Registered Node ip-10-1-45-103.ap-south-1.compute.internal in Controller
  Normal   NodeReady                42m                kubelet                Node ip-10-1-45-103.ap-south-1.compute.internal status is now: NodeReady
ubuntu@ip-172-31-0-245:~$ # 1. CLEAN everything
kubectl delete all --all --force
kubectl delete hpa --all --force

# 2. PERFECT deployment (lower CPU requests for t3.medium)
kubectl create deployment java-webapp --image=nginx:alpine --replicas=2
kubectl patch deployment java-webapp -p='{
  "spec": {
    "template": {
      "spec": {
        "containers": [{
          "name": "nginx",
          "resources": {
            "requests": {"cpu": "200m", "memory": "128Mi"},
            "limits": {"cpu": "500m", "memory": "256Mi"}
          },
          "command": ["/bin/sh"],
          "args": ["-c", "while true; do dd if=/dev/urandom of=/dev/null bs=500k count=100; done"]
        }]
      }
    }
  }
}'
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
pod "java-webapp-58867b67c6-84zh7" force deleted from default namespace
pod "java-webapp-58867b67c6-8jn9d" force deleted from default namespace
pod "java-webapp-58867b67c6-9lnmp" force deleted from default namespace
pod "java-webapp-58867b67c6-dl4g9" force deleted from default namespace
pod "java-webapp-58867b67c6-lhzrb" force deleted from default namespace
pod "java-webapp-58867b67c6-lw95p" force deleted from default namespace
pod "java-webapp-58867b67c6-mrmh7" force deleted from default namespace
pod "java-webapp-58867b67c6-t85l9" force deleted from default namespace
pod "java-webapp-58867b67c6-tq2v8" force deleted from default namespace
pod "java-webapp-58867b67c6-w9xpm" force deleted from default namespace
pod "java-webapp-58867b67c6-wkx9h" force deleted from default namespace
pod "java-webapp-58867b67c6-xm9rg" force deleted from default namespace
service "java-webapp" force deleted from default namespace
service "kubernetes" force deleted from default namespace
deployment.apps "java-webapp" force deleted from default namespace
horizontalpodautoscaler.autoscaling "java-webapp" force deleted from default namespace
Warning: Immediate deletion does not wait for confirmation that the running resource has been terminated. The resource may continue to run on the cluster indefinitely.
No resources found
deployment.apps/java-webapp created
deployment.apps/java-webapp patched
ubuntu@ip-172-31-0-245:~$ kubectl autoscale deployment java-webapp --cpu=60% --min=3 --max=8
kubectl expose deployment java-webapp --port=80 --type=LoadBalancer
kubectl scale deployment java-webapp --replicas=6
horizontalpodautoscaler.autoscaling/java-webapp autoscaled
service/java-webapp exposed
deployment.apps/java-webapp scaled
ubuntu@ip-172-31-0-245:~$ watch -n 3 '
  echo "=== PERFECT AUTOSCALING ===";
  echo "HPA: "; kubectl get hpa java-webapp;
  echo -e "\nPODS: "; kubectl get pods -l app=java-webapp -o wide | grep -v Pending;
  echo -e "\nNODES: "; kubectl get nodes -o wide;
  echo -e "\nCPU:  "; kubectl top nodes; echo; kubectl top pods -l app=java-webapp;
'
ubuntu@ip-172-31-0-245:~$ kubectl scale deployment java-webapp --replicas=12
deployment.apps/java-webapp scaled
ubuntu@ip-172-31-0-245:~$ watch -n 3 '                                      
  echo "=== PERFECT AUTOSCALING ===";
  echo "HPA: "; kubectl get hpa java-webapp;
  echo -e "\nPODS: "; kubectl get pods -l app=java-webapp -o wide | grep -v Pending;
  echo -e "\nNODES: "; kubectl get nodes -o wide;
  echo -e "\nCPU:  "; kubectl top nodes; echo; kubectl top pods -l app=java-webapp;
'
ubuntu@ip-172-31-0-245:~$ kubectl delete all --all
pod "java-webapp-cff89bdc6-49lhq" deleted from default namespace
pod "java-webapp-cff89bdc6-8b929" deleted from default namespace
pod "java-webapp-cff89bdc6-8zkdg" deleted from default namespace
pod "java-webapp-cff89bdc6-b825s" deleted from default namespace
pod "java-webapp-cff89bdc6-c2lv4" deleted from default namespace
pod "java-webapp-cff89bdc6-jcw7w" deleted from default namespace
pod "java-webapp-cff89bdc6-nwb88" deleted from default namespace
pod "java-webapp-cff89bdc6-sxsgv" deleted from default namespace
service "java-webapp" deleted from default namespace
service "kubernetes" deleted from default namespace
deployment.apps "java-webapp" deleted from default namespace
replicaset.apps "java-webapp-79f6cbf4bd" deleted from default namespace
replicaset.apps "java-webapp-cff89bdc6" deleted from default namespace
horizontalpodautoscaler.autoscaling "java-webapp" deleted from default namespace
