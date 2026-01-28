Perfect! Let’s adapt everything we just discussed for your existing **Springapp** cluster instead of creating a new one. I’ll give you **all the YAMLs and steps**, fully customized for **Springapp**, including:

* Cluster Autoscaler setup
* IAM policy and IRSA
* Node group labeling for autoscaling

We’ll keep your **existing t3.small worker nodes** and private networking.

---

## **Step 0: Pre-requisites for Springapp Cluster**

1. EKS cluster **Springapp** exists (control plane + managed node group `Springapp-workers`)
2. Worker nodes are **private** (`privateNetworking: true`)
3. IAM OIDC is **enabled** (you already set `iam.withOIDC: true`)
4. `kubectl` configured:

```bash
aws eks --region ap-south-1 update-kubeconfig --name Springapp
kubectl get nodes
```

---

## **Step 1: Create IAM Policy for Cluster Autoscaler**

Cluster Autoscaler requires AWS permissions to scale your node group.

### `springapp-cluster-autoscaler-policy.json`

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
                "ec2:DescribeLaunchTemplateVersions"
            ],
            "Resource": "*"
        }
    ]
}
```

Create the policy in AWS console or CLI:

```bash
aws iam create-policy \
  --policy-name SpringappClusterAutoscalerPolicy \
  --policy-document file://springapp-cluster-autoscaler-policy.json
```

---

## **Step 2: Create IAM Service Account for Cluster Autoscaler**

Use **IRSA** so the CA pod can assume this role:

```bash
eksctl create iamserviceaccount \
  --name cluster-autoscaler \
  --namespace kube-system \
  --cluster Springapp \
  --attach-policy-arn arn:aws:iam::<ACCOUNT_ID>:policy/SpringappClusterAutoscalerPolicy \
  --approve \
  --override-existing-serviceaccounts
```

✅ Notes:

* Replace `<ACCOUNT_ID>` with your AWS account ID
* This will create a service account `cluster-autoscaler` in `kube-system` namespace

---

## **Step 3: Update Node Group Labels for Autoscaling**

Update your node group (`Springapp-workers`) to include:

```yaml
labels:
  k8s.io/cluster-autoscaler/enabled: "true"
  k8s.io/cluster-autoscaler/Springapp: "owned"
```

If you need to patch live nodes:

```bash
eksctl utils update-nodegroup-labels \
  --cluster Springapp \
  --name Springapp-workers \
  --labels k8s.io/cluster-autoscaler/enabled=true,k8s.io/cluster-autoscaler/Springapp=owned
```

---

## **Step 4: Deploy Cluster Autoscaler**

### `springapp-cluster-autoscaler.yaml`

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
        eks.amazonaws.com/role-arn: arn:aws:iam::<ACCOUNT_ID>:role/eksctl-Springapp-addon-iamserviceaccount-KubeSystem-cluster-autoscaler-Role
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
            - --nodes=1:3:Springapp-workers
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

## **Step 5: Deploy Cluster Autoscaler**

```bash
kubectl apply -f springapp-cluster-autoscaler.yaml
kubectl -n kube-system logs -f deployment/cluster-autoscaler
```

Check that CA starts and detects your node group:

```
I0128 12:00:01 Cluster-Autoscaler 1.28.0: Starting
I0128 12:00:02 Scale-up enabled: Springapp-workers
```

---

## **Step 6: Test Autoscaler with Your Deployment**

```bash
kubectl apply -f javaweb-deployment.yaml
kubectl scale deployment javaweb-deployment --replicas=5
kubectl get nodes -w
```

Cluster Autoscaler will **add nodes** as needed up to `maxSize` of your node group.

---

✅ **Summary of Springapp Cluster CA Setup**

1. IAM policy → attach to service account
2. IAM service account with IRSA → CA pod assumes it
3. Node group labels → tell CA which nodes to scale
4. Cluster Autoscaler deployment → configured with proper node limits
5. Test with scaling your app

---

I can also provide a **fully ready-to-apply Springapp setup** where:

* Cluster Autoscaler IAM service account
* Deployment YAML
* Node group labels
* All in **one folder with all YAMLs**

This lets you deploy the autoscaler in **3 commands**.

Do you want me to prepare that full ready-to-deploy package?
