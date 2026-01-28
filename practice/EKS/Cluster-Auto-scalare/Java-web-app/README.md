Perfect! Let’s design this carefully, step by step. Since you want a **Cluster Autoscaler (CA)** for your EKS cluster with your deployment, we’ll cover everything from scratch with all prerequisites, IAM roles, and Kubernetes manifests. I’ll also explain why each step is needed.

---

## **Step 0: Pre-requisites**

Before deploying Cluster Autoscaler:

1. **EKS Cluster** is up and running.

   * Example: `Java-web-app` in `ap-south-1`
   * Private worker nodes deployed with managed node groups
   * IAM OIDC provider enabled

2. **Node Group Labeling**

   * Your worker nodes should have proper **tag/labels** so Cluster Autoscaler knows which nodes to scale.
   * We can use labels `k8s.io/cluster-autoscaler/enabled=true` and `k8s.io/cluster-autoscaler/<cluster-name>=owned`.

3. **kubectl access**

   * Make sure your `kubectl` is configured for the EKS cluster:

```bash
aws eks --region ap-south-1 update-kubeconfig --name Java-web-app
kubectl get nodes
```

4. **IAM OIDC provider enabled** for the cluster (you did this already in your YAML).

   * Required for IRSA so CA pod can get permissions to scale nodes.

5. **Helm installed** (optional) or we can do raw YAML manifests.

---

## **Step 1: IAM policy for Cluster Autoscaler**

Cluster Autoscaler requires permissions to:

* Describe, scale, terminate EC2 instances
* Read EKS node groups
* Tag resources

Here’s a minimal IAM policy:

### `cluster-autoscaler-policy.json`

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "autoscaling:DescribeAutoScalingGroups",
                "autoscaling:DescribeAutoScalingInstances",
                "autoscaling:DescribeTags",
                "autoscaling:SetDesiredCapacity",
                "autoscaling:TerminateInstanceInAutoScalingGroup",
                "autoscaling:DescribeLaunchConfigurations",
                "autoscaling:DescribeTags",
                "ec2:DescribeLaunchTemplateVersions"
            ],
            "Resource": "*"
        }
    ]
}
```

---

## **Step 2: Create IAM Role for Cluster Autoscaler**

We will create **IAM role with trust relationship for IRSA** so Kubernetes pod can assume it.

### Steps:

1. **Create IAM role** using eksctl:

```bash
eksctl create iamserviceaccount \
  --name cluster-autoscaler \
  --namespace kube-system \
  --cluster Java-web-app \
  --attach-policy-arn arn:aws:iam::<ACCOUNT_ID>:policy/ClusterAutoscalerPolicy \
  --approve \
  --override-existing-serviceaccounts
```

Notes:

* `--namespace kube-system` → required for CA
* Replace `<ACCOUNT_ID>` with your AWS account ID
* This will create a Kubernetes service account **with the IAM role attached via IRSA**

---

## **Step 3: Deploy Cluster Autoscaler YAML**

Here’s a **full deployment manifest** for your cluster:

### `cluster-autoscaler.yaml`

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cluster-autoscaler
  namespace: kube-system
  labels:
    app: cluster-autoscaler
spec:
  replicas: 1
  selector:
    matchLabels:
      app: cluster-autoscaler
  template:
    metadata:
      labels:
        app: cluster-autoscaler
      annotations:
        # This links the pod to the IAM role created in step 2
        eks.amazonaws.com/role-arn: arn:aws:iam::<ACCOUNT_ID>:role/eksctl-Java-web-app-addon-iamserviceaccount-KubeSystem-ClusterAutoscaler-Role
    spec:
      serviceAccountName: cluster-autoscaler
      containers:
        - name: cluster-autoscaler
          image: k8s.gcr.io/autoscaling/cluster-autoscaler:v1.28.0
          command:
            - ./cluster-autoscaler
            - --v=4
            - --stderrthreshold=info
            - --cloud-provider=aws
            - --skip-nodes-with-local-storage=false
            - --expander=least-waste
            - --nodes=1:3:javawebapp-workers
          resources:
            limits:
              cpu: 100m
              memory: 300Mi
            requests:
              cpu: 100m
              memory: 300Mi
      tolerations:
        - key: "node-role.kubernetes.io/control-plane"
          operator: "Exists"
          effect: "NoSchedule"
```

---

### **Step 4: Annotate Node Group for Cluster Autoscaler**

Cluster Autoscaler only scales nodes that have proper tags/labels.
Add the following to your **node group YAML**:

```yaml
labels:
  k8s.io/cluster-autoscaler/enabled: "true"
  k8s.io/cluster-autoscaler/Java-web-app: "owned"
```

---

### **Step 5: Deploy Cluster Autoscaler**

```bash
kubectl apply -f cluster-autoscaler.yaml
```

Check logs:

```bash
kubectl -n kube-system logs -f deployment/cluster-autoscaler
```

You should see messages like:

```
I0128 12:00:00 Cluster-Autoscaler 1.28.0: Starting
I0128 12:00:01 Scale-up enabled: ...
```

---

### ✅ **Step 6: Test Autoscaler**

1. Deploy your app (`javaweb-deployment.yaml`) with NodePort.
2. Increase `replicas` to a number that **cannot fit into current nodegroup**:

```bash
kubectl scale deployment javaweb-deployment --replicas=5
```

3. Watch **Cluster Autoscaler** add new nodes:

```bash
kubectl get nodes -w
```

---

## **Summary: Complete Steps Order**

1. Deploy **EKS Cluster** with worker node group (private networking, IRSA enabled)
2. Create **IAM policy** for Cluster Autoscaler
3. Create **IAM service account** with IRSA for Cluster Autoscaler
4. Annotate worker node groups (`k8s.io/cluster-autoscaler/...`)
5. Deploy **Cluster Autoscaler Deployment**
6. Deploy **your Java web app**
7. Test autoscaling by increasing replicas

---

If you want, I can create **all YAMLs fully ready to deploy** in **one go**, including:

* IAM policy JSON
* IAM service account manifest
* Cluster Autoscaler deployment
* Node group labels updated

That way you can literally run 3-4 commands and have CA working.

Do you want me to do that?
