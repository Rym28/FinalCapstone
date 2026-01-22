variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "instance_name" {
  type    = string
  default = "devsecops-capstone-vm"
}

variable "ami_id" {
  type    = string
  default = "ami-0b6c6ebed2801a5cb"
}

variable "cluster_name" {
  type    = string
  default = "devsecops-capstone"
}
variable "instance_type" {
  type    = string
  default = "t3.medium"
}
variable "worker_count" {
  type    = number
  default = 2
}
variable "root_volume_size" {
  type    = number
  default = 50
}

variable "ssh_user" {
  type    = string
  default = "ubuntu"
}

variable "pod_cidr" {
  type    = string
  default = "192.168.0.0/16"
}

variable "cni" {
  type    = string
  default = "calico"
}
