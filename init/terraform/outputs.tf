output "lightsail_instance_name" {
  description = "Name of the Lightsail compute instance"
  value       = aws_lightsail_instance.app.name
}

output "lightsail_instance_ip" {
  description = "Static public IP attached to the Lightsail instance"
  value       = aws_lightsail_static_ip.app.ip_address
}

output "lightsail_lb_dns" {
  description = "DNS name of the optional Lightsail load balancer"
  value       = var.enable_lightsail_lb ? aws_lightsail_lb.app[0].dns_name : ""
}

output "shared_vpc_id" {
  description = "ID of the shared VPC referenced from the automation hub project"
  value       = data.aws_vpc.shared.id
}

output "shared_public_subnet_ids" {
  description = "Public subnet IDs gathered from the shared VPC"
  value       = data.aws_subnets.public.ids
}

output "shared_lightsail_security_group_id" {
  description = "Lightsail security group ID from the shared Terraform stack"
  value       = data.aws_security_group.lightsail.id
}

output "shared_alb_arn" {
  description = "ARN of the pre-existing shared ALB (empty if not provided)"
  value       = length(data.aws_lb.shared) > 0 ? data.aws_lb.shared[0].arn : ""
}
