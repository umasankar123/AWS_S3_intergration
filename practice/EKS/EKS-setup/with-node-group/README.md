**eksctl WITHOUT Auto Mode - Only Worker Node Groups (Recommended for your setup)**

**Why this method:**
- ✅ Full control over node sizing/scaling (no Karpenter surprises)
- ✅ Matches your Console experience exactly 
- ✅ IaC for Git/TCS deployments
- ✅ Predictable costs/performance for Springapp

## Complete Files (Your VPC + Settings)

**1. `springapp-cluster.yaml` (Cluster Control Plane Only)**
```yaml
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig

metadata:
  name: Springapp
  region: ap-south-1
  version: "1.32"
  tags:
    Environment: dev
    Workload: Springapp
    Owner: devops

vpc:
  id: vpc-0996ef665c456ebe5
  subnets:
    private:
      ap-south-1a:
        id: subnet-040cf03748dadb573 
      ap-south-1b:
        id: subnet-0bc9ab9a652bddaf0
      ap-south-1c:
        id: subnet-098c34089892e6586      
iam:
  withOIDC: true
```
---

## ✅ Step 2: Install EBS CSI **the right way** (IRSA)

After the nodegroup is created successfully:

```bash
eksctl create addon \
  --cluster Springapp \
  --region ap-south-1 \
  --name aws-ebs-csi-driver
```

eksctl will:

* create the IAM role
* attach the correct policy
* use OIDC (which you already enabled ✔)

---


# NO Auto Mode - only manual node groups


**2. `springapp-workers.yaml` (Your Exact Worker Node Group)**
```yaml
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig

metadata:
  name: Springapp
  region: ap-south-1

managedNodeGroups:
  - name: Springapp-workers
    instanceType: t3.medium          # Changed from t3.small
    minSize: 1
    maxSize: 3
    desiredCapacity: 1
    iam:
      instanceRoleARN: arn:aws:iam::059549154358:role/Springapp-workers     # Your existing role
      attachPolicyARNs:
        - arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy
        - arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly
        - arn:aws:iam::aws:policy/AmazonEBSCSIDriverPolicy
    privateNetworking: true
    labels: 
      app: Springapp
      tier: worker
    tags:
      Environment: dev
      Workload: Springapp
      Owner: devops
    volumeSize: 20
    amiFamily: AmazonLinux2023
    securityGroups:
      attachIDs:
        - sg-03c1c8d79fc0662a2     # Your cluster SG
```

## Deployment Commands (2 Steps)

```bash
# STEP 1: Create cluster control plane (10 mins)
eksctl create cluster -f springapp-cluster.yaml

# STEP 2: Add worker nodes (5 mins)  
eksctl create nodegroup -f springapp-workers.yaml

# Verify
kubectl get nodes -l app=Springapp,tier=worker
kubectl get pods -A
```

## Expected Result
```
NAME                   STATUS   ROLES    AGE   VERSION
ip-xxx.ap-south-1.compute.internal   Ready    <none>   5m    v1.32.x
```

**Result**: Clean setup with **exactly 1 node group** matching your Console config. No Auto Mode interference. Perfect for Spring Boot deployments and TCS compliance.

**Save both YAMLs in Git.** Delete: `eksctl delete cluster Springapp --disable-nodegroup-eviction`. Reproducible every time! 🚀
