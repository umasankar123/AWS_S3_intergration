output "master_ip" {
  value = module.master.public_ip
}

output "worker_ips" {
  value = { for k, w in module.workers : k => w.public_ip }
}
