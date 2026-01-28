Got it! You want to **completely tear down the EKS cluster** called `Springapp`, including **all VPCs, subnets, security groups, nodegroups, and other AWS resources** that `eksctl` created. Here's the safe and thorough way to do it.

---

### **1️⃣ Delete the cluster with `eksctl`**

If the cluster was created with `eksctl`, it tracks all resources it created. You can delete everything with:

```bash
eksctl delete cluster --name Springapp --region ap-south-1
```

What this does:

* Deletes the EKS control plane.
* Deletes all **managed nodegroups**.
* Deletes **VPCs, subnets, security groups, route tables**, and other resources created by `eksctl` (if they are owned by the cluster).
* Deletes IAM roles and policies that `eksctl` created for the cluster.

✅ This is usually all you need.

---

### **2️⃣ Delete leftover IAM Roles and policies (optional)**

Check if there are **any IAM roles created manually** for the cluster:

```bash
aws iam list-roles | grep Springapp
```

If you see leftover roles (like the cluster-autoscaler role), delete them:

```bash
aws iam delete-role --role-name <ROLE_NAME>
```

Also delete any custom IAM policies:

```bash
aws iam delete-policy --policy-arn <POLICY_ARN>
```

---

### **3️⃣ Delete leftover security groups or VPCs (if needed)**

Sometimes `eksctl` doesn’t delete manually attached security groups or VPCs.

* List VPCs:

```bash
aws ec2 describe-vpcs --filters "Name=tag:Name,Values=eksctl-Springapp*"
```

* Delete leftover VPCs (and everything inside them):

```bash
aws ec2 delete-vpc --vpc-id <VPC_ID>
```

⚠️ Make sure the VPC isn’t shared with anything else before deleting.

---

### **4️⃣ Verify deletion**

* Check that no EKS cluster exists:

```bash
eksctl get cluster --region ap-south-1
```

* Check nodes are gone:

```bash
kubectl get nodes
```

* Check VPCs:

```bash
aws ec2 describe-vpcs --filters "Name=tag:Name,Values=eksctl-Springapp*"
```

---

### **Important Notes**

* If you **manually created resources** (like security groups, node IAM roles, or autoscaling groups outside of `eksctl`), you must delete them manually.
* `eksctl delete cluster` is safe for cleaning up **everything it created**, including VPC, subnets, and route tables.

---

If you want, I can give you a **one-liner AWS CLI + eksctl sequence** that safely deletes the Springapp cluster **and all leftover resources** automatically.

Do you want me to do that?
