output "western_azs" {
  value       = data.aws_availability_zones.available.names
  description = "List of available AZs in the region"
}

output "instance_public_ip" {
  value       = module.ec2-instance.public_ip
  description = "Public IP of the EC2 instance"
}
