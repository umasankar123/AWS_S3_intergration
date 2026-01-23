Absolutely! Looking at your current Terraform setup, you’re building a **single VPC, subnet, security group, and a few EC2 instances manually**. To make it **modular, reusable, and clean**, we can break this into **modules**.

Here’s a full plan and structure for a **module-based approach** for your Kubernetes cluster.

---

## 🔹 Suggested Terraform Module Structure

```
terraform/
├── main.tf
├── variables.tf
├── outputs.tf
├── provider.tf
├── modules/
│   ├── vpc/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── security-group/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── ec2-instance/
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── env/
    └── dev.tfvars
```

---

## 🔹 Module: `vpc`

**main.tf**

```hcl
resource "aws_vpc" "this" {
  cidr_block           = var.cidr_block
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = var.tags
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.tags["Name"]}-igw"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidr
  map_public_ip_on_launch = true
  availability_zone       = var.availability_zone

  tags = {
    Name = "${var.tags["Name"]}-public-subnet"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = {
    Name = "${var.tags["Name"]}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
```

**variables.tf**

```hcl
variable "cidr_block" { type = string }
variable "public_subnet_cidr" { type = string }
variable "availability_zone" { type = string }
variable "tags" { type = map(string) }
```

**outputs.tf**

```hcl
output "vpc_id" { value = aws_vpc.this.id }
output "public_subnet_id" { value = aws_subnet.public.id }
```

---

## 🔹 Module: `security-group`

**main.tf**

```hcl
resource "aws_security_group" "this" {
  name_prefix = var.name_prefix
  vpc_id      = var.vpc_id

  # SSH, HTTP, HTTPS
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Kubernetes internal communication
  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.tags
}
```

**variables.tf**

```hcl
variable "vpc_id" { type = string }
variable "name_prefix" { type = string }
variable "tags" { type = map(string) }
```

**outputs.tf**

```hcl
output "security_group_id" { value = aws_security_group.this.id }
```

---

## 🔹 Module: `ec2-instance`

**main.tf**

```hcl
resource "aws_instance" "this" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.security_group_ids
  key_name                    = var.key_pair_name
  source_dest_check           = false
  associate_public_ip_address = true

  tags = merge(var.tags, { Role = var.role })
}
```

**variables.tf**

```hcl
variable "ami_id" { type = string }
variable "instance_type" { type = string }
variable "subnet_id" { type = string }
variable "security_group_ids" { type = list(string) }
variable "key_pair_name" { type = string }
variable "role" { type = string }
variable "tags" { type = map(string) }
```

**outputs.tf**

```hcl
output "public_ip" { value = aws_instance.this.public_ip }
output "private_ip" { value = aws_instance.this.private_ip }
```

---

## 🔹 Root `main.tf`

```hcl
provider "aws" {
  region = var.region
}

module "vpc" {
  source             = "./modules/vpc"
  cidr_block         = "10.0.0.0/16"
  public_subnet_cidr = "10.0.1.0/24"
  availability_zone  = var.availability_zone
  tags               = { Name = "k8s-vpc", Environment = "production" }
}

module "sg" {
  source      = "./modules/security-group"
  vpc_id      = module.vpc.vpc_id
  name_prefix = "k8s-prod"
  tags        = { Name = "k8s-cluster-sg", Environment = "production" }
}

module "master" {
  source             = "./modules/ec2-instance"
  ami_id             = var.ami_id
  instance_type      = "c7i-flex.large"
  subnet_id          = module.vpc.public_subnet_id
  security_group_ids = [module.sg.security_group_id]
  key_pair_name      = var.key_pair_name
  role               = "master"
  tags               = { Name = "Java-master", Environment = "production", KubernetesCluster = "Java-web-app" }
}

module "worker1" {
  source             = "./modules/ec2-instance"
  ami_id             = var.ami_id
  instance_type      = "t3.small"
  subnet_id          = module.vpc.public_subnet_id
  security_group_ids = [module.sg.security_group_id]
  key_pair_name      = var.key_pair_name
  role               = "worker"
  tags               = { Name = "Java-worker1", Environment = "production", KubernetesCluster = "Java-web-app", WorkerNumber = "1" }
}

module "worker2" {
  source             = "./modules/ec2-instance"
  ami_id             = var.ami_id
  instance_type      = "t3.small"
  subnet_id          = module.vpc.public_subnet_id
  security_group_ids = [module.sg.security_group_id]
  key_pair_name      = var.key_pair_name
  role               = "worker"
  tags               = { Name = "Java-worker2", Environment = "production", KubernetesCluster = "Java-web-app", WorkerNumber = "2" }
}
```

---

## 🔹 Root Outputs

```hcl
output "master_ip" { value = module.master.public_ip }
output "worker1_ip" { value = module.worker1.public_ip }
output "worker2_ip" { value = module.worker2.public_ip }
```

---

## ✅ Suggestions / Improvements

1. **Module Reusability** – You can now easily spin up another cluster by changing variable values.
2. **Dynamic Workers** – Use a `count` or `for_each` in `ec2-instance` module to create multiple workers without repeating blocks.
3. **Private subnets / NAT** – For production, move worker nodes to private subnets with NAT gateway.
4. **Tags standardization** – Use `merge(var.tags, { Role = var.role })` to avoid duplication.
5. **Security Groups** – Consider splitting into `master-sg` and `worker-sg` for more granular rules.
6. **Terraform State** – Use S3 + DynamoDB for remote state locking.

---

If you want, I can rewrite your **worker instances with `for_each`** so you don’t need to create `worker1`, `worker2` blocks manually — it will automatically scale workers from a single variable. This makes it **production-ready and DRY**.

Do you want me to do that?
-------------

Perfect! Let’s make your **worker nodes dynamic** using `for_each`. This way, you can just define a **list of workers** and Terraform will create them automatically.

Here’s the **updated module-based setup**:

---

## 🔹 Root `main.tf` (dynamic workers)

```hcl
provider "aws" {
  region = var.region
}

# VPC Module
module "vpc" {
  source             = "./modules/vpc"
  cidr_block         = "10.0.0.0/16"
  public_subnet_cidr = "10.0.1.0/24"
  availability_zone  = var.availability_zone
  tags               = { Name = "k8s-vpc", Environment = "production" }
}

# Security Group Module
module "sg" {
  source      = "./modules/security-group"
  vpc_id      = module.vpc.vpc_id
  name_prefix = "k8s-prod"
  tags        = { Name = "k8s-cluster-sg", Environment = "production" }
}

# Master Node
module "master" {
  source             = "./modules/ec2-instance"
  ami_id             = var.ami_id
  instance_type      = "c7i-flex.large"
  subnet_id          = module.vpc.public_subnet_id
  security_group_ids = [module.sg.security_group_id]
  key_pair_name      = var.key_pair_name
  role               = "master"
  tags               = { Name = "Java-master", Environment = "production", KubernetesCluster = "Java-web-app" }
}

# Worker Nodes (dynamic)
module "workers" {
  source             = "./modules/ec2-instance"
  for_each           = var.workers
  ami_id             = var.ami_id
  instance_type      = each.value.instance_type
  subnet_id          = module.vpc.public_subnet_id
  security_group_ids = [module.sg.security_group_id]
  key_pair_name      = var.key_pair_name
  role               = "worker"
  tags               = merge(
    { Name = each.key, Environment = "production", KubernetesCluster = "Java-web-app" },
    each.value.extra_tags
  )
}
```

---

## 🔹 Root `variables.tf` (dynamic workers)

```hcl
variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "availability_zone" {
  description = "AWS Availability Zone"
  type        = string
  default     = "ap-south-1a"
}

variable "ami_id" {
  description = "Ubuntu AMI ID"
  type        = string
  default     = "ami-02b8269d5e85954ef"
}

variable "key_pair_name" {
  description = "Existing AWS EC2 Key Pair name"
  type        = string
  default     = "uma"
}

# Workers list (key = name, value = instance_type and optional extra_tags)
variable "workers" {
  description = "List of worker nodes"
  type = map(object({
    instance_type = string
    extra_tags    = map(string)
  }))
  default = {
    "Java-worker1" = { instance_type = "t3.small", extra_tags = { WorkerNumber = "1" } }
    "Java-worker2" = { instance_type = "t3.small", extra_tags = { WorkerNumber = "2" } }
  }
}
```

---

## 🔹 Root `outputs.tf`

```hcl
output "master_ip" {
  value = module.master.public_ip
}

output "worker_ips" {
  value = { for k, w in module.workers : k => w.public_ip }
}
```

---

✅ **Benefits of this approach**

1. Add a new worker: just update `var.workers` — no new Terraform blocks needed.
2. Scales automatically.
3. Cleaner, DRY code.
4. Can combine with Terraform `count` if needed for simpler lists.

---

If you want, I can **also create the full Ansible + Terraform integration** so that after the instances are created, the **cluster auto-joins workers to the master** and sets up **CNI (Calico or Flannel)** automatically.

Do you want me to do that next?

