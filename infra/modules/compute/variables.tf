variable "ami_id" {
  type = string
}
variable "subnet_id" {
  type = string
}
variable "security_group_id" {
  type = string
}

variable "cluster_name" {
  type = string
}
variable "instance_type" {
  type = string
}
variable "worker_count" {
  type = number
}
variable "root_volume_size" {
  type = number
}

variable "ssh_user" {
  type = string
}

variable "pod_cidr" {
  type = string
}

variable "cni" {
  type = string
}


/*variable "instance_name" {
  type = string
}

variable "security_group_id" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "ami_id" {
  type = string
}
*/
