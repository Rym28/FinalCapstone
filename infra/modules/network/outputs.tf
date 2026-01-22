output "security_group_id" {
  value = aws_security_group.capstone_sg.id
}

output "subnet_id" {
  value = data.aws_subnets.default.ids[0]
}
