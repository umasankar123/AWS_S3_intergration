Manual AWS EKS cluster creation via Console UI follows a wizard-based flow, ideal for visual verification in DevOps workflows like your TCS projects. Use ap-south-1 (Mumbai) for Bengaluru; ensure IAM user has AmazonEKSClusterPolicy permissions and VPC with 2+ subnets ready. Process takes 15-25 minutes total. [docs.aws.amazon](https://docs.aws.amazon.com/eks/latest/userguide/getting-started-console.html)

## Access EKS Console
1. Log into AWS Console > search "EKS" > Clusters dashboard.
2. Click **"Add cluster"** > **"Create". [youtube](https://www.youtube.com/watch?v=oDYtISiYFwk)

## Configure Cluster Basics
- **Name**: `my-manual-eks-cluster`.
- **Kubernetes version**: Latest (e.g., 1.33).
- **Cluster service role**: Select **"Create new role"** or existing with AmazonEKSClusterPolicy attached (auto-creates if none). [youtube](https://www.youtube.com/watch?v=ziJxFW-iL6o)
- **Tags**: Add `Environment=dev`, `Project=TCS` (optional). [docs.aws.amazon](https://docs.aws.amazon.com/eks/latest/userguide/getting-started-console.html)

## Networking Setup
- **VPC**: Select existing (default or custom with private subnets across 2+ AZs).
- **Subnets**: Choose ≥2 private subnets (e.g., ap-south-1a, ap-south-1b).
- **Security groups**: Create/edit inbound rules for 443/TCP (Kubernetes API). [aws.amazon](https://aws.amazon.com/eks/getting-started/)

## Cluster Access & Add-ons
- **Authentication mode**: Configmap + EKS API (default).
- **Access policy**: Create policy for cluster admin access.
- **Add-ons**: Enable VPC-CNI, CoreDNS, kube-proxy (defaults); skip others initially. [youtube](https://www.youtube.com/watch?v=ziJxFW-iL6o)

## Review & Create
- Review settings (endpoint public access on, private optional).
- Click **"Create"**; wait for **ACTIVE** status (10-15 mins). [youtube](https://www.youtube.com/watch?v=oDYtISiYFwk)

## Add Managed Node Group
1. Select cluster > **Compute** tab > **"Add node group"** > **"Create managed node group".
2. **Name**: `standard-workers`.
3. **Node IAM role**: Create new with AmazonEKSWorkerNodePolicy, AmazonEC2ContainerRegistryReadOnly, AmazonEBSCSIDriverPolicy.
4. **Instance types**: t3.medium (2 nodes min=1, max=4).
5. **Subnets**: Same as cluster.
6. Click **"Create"**; wait for **ACTIVE** (5-10 mins). [youtube](https://www.youtube.com/watch?v=oDYtISiYFwk)

## Connect & Verify
Install kubectl locally, run `aws eks update-kubeconfig --region ap-south-1 --name my-manual-eks-cluster`. Test: `kubectl get nodes` (shows workers), `kubectl get svc`. [aws.amazon](https://aws.amazon.com/eks/getting-started/)

---------------------------------------
Page-1
---------------------------------------
Your EKS "Springapp" cluster configuration looks solid overall for a basic Spring Boot app deployment in ap-south-1, with Auto Mode simplifying management. However, make a few security hardening tweaks before clicking **Create** to align with TCS DevOps best practices. Here's the review:

## Recommended Changes
- **Cluster endpoint access**: Change **Public access source allowlist** from `0.0.0.0/0` to your **specific IP/CIDR** (e.g., `203.0.113.0/24` or your office VPN range). Never expose API server publicly in production.
- **Control plane logs**: Enable **API, Audit, Authenticator** (minimum) for troubleshooting compliance.
- **Tags**: Add `Environment=dev`, `Project=Springapp`, `Owner=your-team` for cost allocation.
- **Node IAM role**: Verify `AmazonEKSAutoNodeRole` has required policies: `AmazonEKSWorkerNodePolicy`, `AmazonEC2ContainerRegistryReadOnly`, `AmazonEBSCSIDriverPolicy`.

## Configuration Status
| Section | Status | Action |
|---------|--------|--------|
| **Cluster** | ✅ Good | Add tags only |
| **Networking** | ⚠️ Warning | Restrict public access CIDR |
| **Observability** | ⚠️ Warning | Enable API/Audit logs |
| **Add-ons** | ✅ Perfect | coredns, kube-proxy, vpc-cni, metrics-server all correct |
| **Node pools** | ✅ Good | Auto-managed general-purpose + system |

## Post-Creation Steps
After **Create** (15-20 mins):
```
aws eks update-kubeconfig --region ap-south-1 --name Springapp
kubectl get nodes
kubectl get pods -A
```

**Verdict**: Click **Create** after fixing the public access CIDR and adding tags. The Auto Mode + built-in node pools make this production-ready for Spring app workloads. [docs.aws.amazon](https://docs.aws.amazon.com/eks/latest/userguide/getting-started-console.html)
-----------------
Page-2
----------------

**kubectl is trying to connect to a local Kubernetes server (localhost:8080) instead of your EKS "Springapp" cluster.** This happens when kubeconfig isn't properly updated or wrong context is active.

## Quick Fix Steps

**1. Update kubeconfig for your EKS cluster:**
```bash
aws eks update-kubeconfig --region ap-south-1 --name Springapp
```

**2. Verify the correct context is active:**
```bash
kubectl config current-context
```
Should show: `arn:aws:eks:ap-south-1:059549154358:cluster/Springapp`

**3. If wrong context, switch to EKS:**
```bash
kubectl config use-context arn:aws:eks:ap-south-1:059549154358:cluster/Springapp
```

**4. Test connection:**
```bash
kubectl get nodes
kubectl get svc
```

## Verify AWS CLI Setup
```bash
aws sts get-caller-identity  # Should show your account 059549154358
aws eks describe-cluster --name Springapp --region ap-south-1  # Should show ACTIVE cluster
```

## Common Issues & Solutions
| Issue | Command | Expected Output |
|-------|---------|-----------------|
| Wrong context | `kubectl config get-contexts` | `*` next to Springapp context |
| No AWS credentials | `aws configure list` | Valid access keys |
| Cluster not ready | AWS Console EKS > Springapp | Status: **ACTIVE** |

**Most likely**: Run `aws eks update-kubeconfig --region ap-south-1 --name Springapp` first, then `kubectl get nodes`. Your cluster nodes should appear once connected properly.
--------------
Page-3
-------------

**Perfect! That's EKS Auto Mode working exactly as designed.** You don't need to create manual node groups because Auto Mode automatically provisions nodes using Karpenter when pods are scheduled.

## Why You See a Node Without Manual Node Groups

Your Springapp cluster has **EKS Auto Mode: Enabled** with **Built-in node pools: general-purpose, system**. Here's what happened:

```
Your pod deployed → Auto Mode detected demand → 
Karpenter provisioned i-074e47dfdaee21d0a (c7i-flex.large) → 
Node marked "Managed by: Auto Mode" → Status: Ready
```

## Auto Mode Node Details
```
Node: i-074e47dfdaee21d0a
Instance: c7i-flex.large (compute-optimized, good for Spring Boot)
Managed by: Auto Mode (Karpenter)
Pool type: system/general-purpose
Status: ✅ Ready (39 mins ago)
```

## Verify Your Setup
```bash
kubectl get nodes -o wide
kubectl get pods -n kube-system -l app.kubernetes.io/name=karpenter
kubectl describe node i-074e47dfdaee21d0a | grep -i karpenter
```

**Expected**: You'll see Karpenter pods running in `kube-system` namespace managing this node automatically.

## Key Benefits (Your TCS DevOps Context)
- **Zero node management**: No `eksctl create nodegroup` needed
- **Auto-scaling**: Scales to zero when idle, up instantly for pods
- **Right-sizing**: Picks optimal instances (c7i-flex.large here)
- **Auto-upgrades**: Nodes upgraded every 21 days automatically
- **Cost-optimized**: Uses flex instances + spot when possible

## Current Status: ✅ Production Ready
```
Cluster: ACTIVE
Nodes: 1/1 Ready (Auto-provisioned)
Add-ons: coredns, kube-proxy, vpc-cni, metrics-server ✅
Your Spring app pods: Running ✅
```

**No changes needed.** Your pods are running perfectly on the auto-provisioned node. EKS Auto Mode is doing exactly what you paid for - managing infrastructure while you focus on applications.

**Next**: Deploy more Spring Boot workloads - Auto Mode will provision additional nodes as needed!
-------
Page-3
-------

**Your Springapp-workers node group config is good for dev workloads but needs optimization since you already have EKS Auto Mode running.** Here's the review:

## Recommended Changes (Priority Order)

| Section | Current | Recommendation | Reason |
|---------|---------|----------------|--------|
| **Capacity type** | On-Demand | ✅ **Keep On-Demand** | Auto Mode uses Spot; manual group provides guaranteed capacity |
| **Instance types** | t3.small | ⚠️ **Change to t3.medium** | 2 vCPU/4GiB better for Spring Boot (t3.small often OOMs) |
| **Disk size** | 20 GiB | ✅ **Keep 20 GiB** | Sufficient for dev Spring app |
| **Scaling** | 1-1-3 | ✅ **Keep as-is** | Reasonable dev sizing |
| **Labels** | app=Springapp, tier=worker | ✅ **Perfect** | Good for workload isolation |
| **Tags** | Environment=dev, Workload=Springapp, Owner=devops | ✅ **Perfect** | Cost allocation ready |
| **Node IAM role** | Springapp-workers | ⚠️ **Verify policies** | Must have EKSWorkerNodePolicy + ECRReadOnly + EBSCSIDriverPolicy |
| **Remote access** | off | ✅ **Keep off** | Security best practice |

## Key Considerations with Auto Mode

```
Current: Auto Mode (c7i-flex.large system node running your pods)
Proposed: Manual node group (t3.medium dedicated Springapp workers)
```

**Benefits of adding this:**
- Dedicated capacity for Springapp (not shared with system pods)
- Predictable t3.medium performance vs Auto Mode's variable instances
- Labels enable `kubectl` workload selection

## Final Verdict
**Click "Create" after these 2 changes:**
1. **Instance type: t3.medium** (critical for Spring Boot)
2. **Verify node IAM role policies** in IAM Console

## Post-Creation Verification
```bash
kubectl get nodes -l app=Springapp,tier=worker
kubectl get pods -o wide --all-namespaces | grep t3.medium
```

**Result**: Your Springapp pods can run on labeled worker nodes while Auto Mode handles system/bursty workloads. Best of both worlds for TCS DevOps patterns.

**Status: 90% ready → Make t3.medium change → CREATE ✅**

-------------
Page-4
-------------


