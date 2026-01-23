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
