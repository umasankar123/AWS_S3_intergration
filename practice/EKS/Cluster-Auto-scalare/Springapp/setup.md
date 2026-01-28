Got it 👍 I’ll act as an **EKS expert** and walk you through this **cleanly, step-by-step**, assuming:

* **Cluster name:** `Springapp`
* **Node group name:** `Springapp-workers`
* **No IAM policy**
* **No ServiceAccount**
* **No RBAC**
* **No node labels / tags**
* **Goal:** Install and validate **Cluster Autoscaler**

I’ll explain **what is required**, **why**, **how to create it**, and **how to validate each step**.

---

# 1️⃣ What Cluster Autoscaler Needs (High-Level)

Cluster Autoscaler **does NOT work by magic**. It needs:

### AWS side

1. **IAM Policy** – permissions to scale ASGs / Managed NodeGroups
2. **IAM Role** – assumed by Kubernetes
3. **NodeGroup Auto-discovery tags**

### Kubernetes side

4. **ServiceAccount** (with IAM role attached – IRSA)
5. **RBAC** (ClusterRole + Binding)
6. **Cluster Autoscaler Deployment**
7. **Node labels** (optional but recommended)

---

# 2️⃣ Pre-requisites (Must Exist)

Run these checks first:

```bash
aws eks describe-cluster --name Springapp --query "cluster.identity.oidc.issuer" --output text
```

✅ If you see an OIDC URL → good
❌ If empty → IRSA won’t work

---

## 2.1 Enable OIDC Provider (If Not Enabled)

```bash
eksctl utils associate-iam-oidc-provider \
  --cluster Springapp \
  --approve
```

### ✅ Validate

```bash
aws iam list-open-id-connect-providers
```

You should see one for your cluster.

---

# 3️⃣ Create IAM Policy for Cluster Autoscaler

### 3.1 Create Policy JSON

Create file `cluster-autoscaler-policy.json`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "autoscaling:DescribeAutoScalingGroups",
        "autoscaling:DescribeAutoScalingInstances",
        "autoscaling:DescribeLaunchConfigurations",
        "autoscaling:DescribeScalingActivities",
        "autoscaling:SetDesiredCapacity",
        "autoscaling:TerminateInstanceInAutoScalingGroup",
        "ec2:DescribeLaunchTemplateVersions",
        "ec2:DescribeInstanceTypes",
        "ec2:DescribeInstances",
        "ec2:DescribeImages"
      ],
      "Resource": "*"
    }
  ]
}
```

### 3.2 Create IAM Policy

```bash
aws iam create-policy \
  --policy-name EKSClusterAutoscalerPolicy \
  --policy-document file://cluster-autoscaler-policy.json
```

### ✅ Validate

```bash
aws iam list-policies | grep EKSClusterAutoscalerPolicy
```

---

# 4️⃣ Create IAM Role for ServiceAccount (IRSA)

### 4.1 Get OIDC Provider ID

```bash
aws eks describe-cluster \
  --name Springapp \
  --query "cluster.identity.oidc.issuer" \
  --output text
```

Example:

```
https://oidc.eks.us-east-1.amazonaws.com/id/EXAMPLED539D4633E53DE1B716D3041E
```

OIDC ID = last part.

---

### 4.2 Create Trust Policy

Create `cluster-autoscaler-trust.json`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::<ACCOUNT_ID>:oidc-provider/<OIDC_PROVIDER>"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "<OIDC_PROVIDER>:sub": "system:serviceaccount:kube-system:cluster-autoscaler"
        }
      }
    }
  ]
}
```

Replace:

* `<ACCOUNT_ID>`
* `<OIDC_PROVIDER>`

---

### 4.3 Create IAM Role

```bash
aws iam create-role \
  --role-name EKSClusterAutoscalerRole \
  --assume-role-policy-document file://cluster-autoscaler-trust.json
```

Attach policy:

```bash
aws iam attach-role-policy \
  --role-name EKSClusterAutoscalerRole \
  --policy-arn arn:aws:iam::<ACCOUNT_ID>:policy/EKSClusterAutoscalerPolicy
```

### ✅ Validate

```bash
aws iam get-role --role-name EKSClusterAutoscalerRole
```

---

# 5️⃣ Tag Node Group for Auto-Discovery (VERY IMPORTANT)

Cluster Autoscaler **will not scale unless tags exist**.

### 5.1 Required Tags

Apply to **Auto Scaling Group** backing `Springapp-workers`:

```text
k8s.io/cluster-autoscaler/enabled = true
k8s.io/cluster-autoscaler/Springapp = owned
```

### 5.2 Apply via AWS CLI

Find ASG:

```bash
aws autoscaling describe-auto-scaling-groups \
  --query "AutoScalingGroups[?contains(AutoScalingGroupName,'Springapp-workers')].AutoScalingGroupName" \
  --output text
```

Tag it:

```bash
aws autoscaling create-or-update-tags \
  --tags ResourceId=<ASG_NAME>,ResourceType=auto-scaling-group,Key=k8s.io/cluster-autoscaler/enabled,Value=true,PropagateAtLaunch=true \
         ResourceId=<ASG_NAME>,ResourceType=auto-scaling-group,Key=k8s.io/cluster-autoscaler/Springapp,Value=owned,PropagateAtLaunch=true
```

### ✅ Validate

```bash
aws autoscaling describe-tags --filters Name=auto-scaling-group,Values=<ASG_NAME>
```

---

# 6️⃣ Create Kubernetes ServiceAccount

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: cluster-autoscaler
  namespace: kube-system
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::<ACCOUNT_ID>:role/EKSClusterAutoscalerRole
```

Apply:

```bash
kubectl apply -f serviceaccount.yaml
```

### ✅ Validate

```bash
kubectl get sa cluster-autoscaler -n kube-system -o yaml
```

Check annotation exists.

---

# 7️⃣ Create RBAC (ClusterRole + Binding)

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: cluster-autoscaler
rules:
- apiGroups: [""]
  resources: ["events","endpoints"]
  verbs: ["create","patch"]
- apiGroups: [""]
  resources: ["pods/eviction"]
  verbs: ["create"]
- apiGroups: [""]
  resources: ["pods/status"]
  verbs: ["update"]
- apiGroups: [""]
  resources: ["endpoints"]
  verbs: ["get","list","watch"]
- apiGroups: ["apps"]
  resources: ["replicasets","statefulsets"]
  verbs: ["list","watch"]
- apiGroups: ["extensions"]
  resources: ["replicasets"]
  verbs: ["list","watch"]
- apiGroups: [""]
  resources: ["nodes"]
  verbs: ["watch","list","get","update"]
```

Binding:

```yaml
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
```

Apply:

```bash
kubectl apply -f rbac.yaml
```

### ✅ Validate

```bash
kubectl get clusterrole cluster-autoscaler
kubectl get clusterrolebinding cluster-autoscaler
```

---

# 8️⃣ Deploy Cluster Autoscaler

```yaml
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
      - name: cluster-autoscaler
        image: registry.k8s.io/autoscaling/cluster-autoscaler:v1.29.0
        command:
        - ./cluster-autoscaler
        - --cloud-provider=aws
        - --cluster-name=Springapp
        - --balance-similar-node-groups
        - --skip-nodes-with-system-pods=false
        - --skip-nodes-with-local-storage=false
```

Apply:

```bash
kubectl apply -f cluster-autoscaler.yaml
```

---

# 9️⃣ Final Validation (MOST IMPORTANT)

### 9.1 Pod Status

```bash
kubectl get pods -n kube-system | grep cluster-autoscaler
```

✅ Should be `Running`

---

### 9.2 Logs Check

```bash
kubectl logs -n kube-system deploy/cluster-autoscaler
```

✅ Look for:

* `Successfully started cluster-autoscaler`
* `Regenerating node groups`
* ❌ No `AccessDenied`

---

### 9.3 Test Scaling

Create a pod that requests high CPU:

```bash
kubectl run test-scale --image=nginx --requests='cpu=2000m'
```

Watch nodes:

```bash
kubectl get nodes -w
```

✅ New node should appear

---

## 🔥 Common Issues

* **No ASG tags** → autoscaler does nothing
* **Wrong IAM trust policy** → AccessDenied
* **Wrong cluster name flag** → no discovery

---

If you want, next I can:

* Tune scale-up/scale-down behavior
* Add node labels & taints
* Explain **Managed NodeGroup vs Self-managed**
* Convert this to **Helm-based installation**

Just tell me 👍
