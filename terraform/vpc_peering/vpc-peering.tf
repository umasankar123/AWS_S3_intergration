# VPC Peering connection
resource "aws_vpc_peering_connection" "client_to_k8s" {
  vpc_id      = "vpc-0ed9e4c67976bfdf8"     # Replace with your default VPC ID
  peer_vpc_id = aws_vpc.k8s_vpc.id
  auto_accept = true

  tags = {
    Name = "client-to-k8s-peering"
  }
}

# Route in default VPC to reach k8s_vpc
resource "aws_route" "default_to_k8s" {
  route_table_id            = "rtb-08ed9899c45d6899d"  # Replace with your default VPC route table ID
  destination_cidr_block    = aws_vpc.k8s_vpc.cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.client_to_k8s.id
}

# Route in k8s_vpc to reach default VPC
resource "aws_route" "k8s_to_default" {
  route_table_id            = aws_route_table.k8s_public_rt.id
  destination_cidr_block    = "172.31.0.0/16"           # Usually 172.31.0.0/16 for default VPC
  vpc_peering_connection_id = aws_vpc_peering_connection.client_to_k8s.id
}

# Security group update: allow default VPC CIDR to access K8s API
resource "aws_security_group_rule" "allow_default_vpc_k8s_api" {
  type                     = "ingress"
  from_port                = 6443
  to_port                  = 6443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.k8s_sg.id
  cidr_blocks              = ["172.31.0.0/16"]
  description              = "Allow default VPC clients to access K8s API"
}
