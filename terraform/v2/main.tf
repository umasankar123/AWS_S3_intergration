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
