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
