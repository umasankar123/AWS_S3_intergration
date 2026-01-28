**Best Method for Your TCS DevOps Workflow: eksctl with Config File**

**Why eksctl beats others for you:**
- ✅ **Simplest** (1 command vs Console's 20+ clicks)
- ✅ **IaC ready** (YAML files for Git/Terraform integration) 
- ✅ **Auto Mode support** (your Springapp preference)
- ✅ **Production-grade** (IAM, VPC, OIDC auto-configured)
- ✅ **Your expertise level** (matches Kubernetes/Terraform skills)

## Complete eksctl Files for Springapp Cluster

**1. cluster-config.yaml** (Main cluster + Auto Mode)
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

# Auto Mode (your preference)
eksAutoMode:
  enabled: true
  nodePools:
    - name: system
      instanceTypes: ["c7i.flex.large"]
      minSize: 1
      maxSize: 3
    - name: general-purpose
      instanceTypes: ["t3.medium"]
      minSize: 0
      maxSize: 5

vpc:
  id: vpc-0996ef665c456ebe5  # Your existing VPC
  subnets:
    private:
      ap-south-1a: {id: subnet-0a8c94c24f103244b}
      ap-south-1b: {id: subnet-0bc9ab9a652bddaf0}
      ap-south-1c: {id: subnet-0aa5c19d199d83918}

iam:
  withOIDC: true
  serviceAccounts:
    - metadata:
        name: vpc-cni
        namespace: kube-system
      attachPolicyARNs:
        - arn:aws:iam::059549154358:policy/AmazonEKSVPCRNICNIPolicy
```

**2. nodegroup-config.yaml** (Your manual workers alongside Auto Mode)
```yaml
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig

metadata:
  name: Springapp
  region: ap-south-1

nodeGroups:
  - name: Springapp-workers
    instanceType: t3.medium
    minSize: 1
    maxSize: 3
    desiredCapacity: 1
    iam:
      roleName: Springapp-workers  # Your existing role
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
```

## Deployment Commands (Execute in order)

```bash
# 1. Install eksctl (if not done)
curl --silent --location "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_$(uname -s)_amd64.tar.gz" | tar xz -C /tmp && sudo mv /tmp/eksctl /usr/local/bin

# 2. Create cluster with Auto Mode
eksctl create cluster -f cluster-config.yaml

# 3. Add manual node group (runs alongside Auto Mode)
eksctl create nodegroup -f nodegroup-config.yaml

# 4. Verify
kubectl get nodes -l app=Springapp
aws eks update-kubeconfig --name Springapp --region ap-south-1
kubectl get pods -A
```

## Why This Beats Console/CLI Manual
| Method | Time | Reproducible | Git-Friendly | Auto Mode | Cost |
|--------|------|-------------|-------------|-----------|------|
| **eksctl** | 15 min | ✅ | ✅ | ✅ | $72/mo |
| Console | 25 min | ❌ | ❌ | ✅ | $72/mo |
| AWS CLI | 40 min | ❌ | ❌ | ❌ | $72/mo |
| Terraform | 30 min | ✅ | ✅ | ❌ | $72/mo |

**Save these YAMLs in Git.** Next time: `eksctl create cluster -f cluster-config.yaml`. Perfect for your TCS interview prep and production deployments! 🚀
