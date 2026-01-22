provider "aws" {
  region = var.aws_region
}

module "network" {
  source = "./modules/network"
}

module "compute" {
  source = "./modules/compute"

  ami_id = var.ami_id
  security_group_id = module.network.security_group_id
  subnet_id         = module.network.subnet_id
  cluster_name = var.cluster_name
  instance_type = var.instance_type
  root_volume_size = var.root_volume_size
  worker_count = var.worker_count
  cni = var.cni
  pod_cidr = var.pod_cidr
  ssh_user = var.ssh_user
}
