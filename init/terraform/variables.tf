variable "aws_region" {
  description = "AWS region for Lightsail deployment"
  type        = string
  default     = "ap-southeast-2"
}

variable "project_name" {
  description = "Project slug used for tagging/resource names"
  type        = string
  default     = "timelesslove"
}

variable "environment" {
  description = "Deployment environment identifier"
  type        = string
  default     = "production"
}

variable "git_repository" {
  description = "Git repository URL that will be cloned on the Lightsail instance"
  type        = string
}

variable "git_branch" {
  description = "Branch, tag or commit to checkout on the Lightsail host"
  type        = string
  default     = "main"
}

variable "lightsail_blueprint_id" {
  description = "Lightsail blueprint ID (operating system)"
  type        = string
  default     = "ubuntu_22_04"
}

variable "lightsail_bundle_id" {
  description = "Lightsail bundle (cpu/ram/disk). See aws lightsail get-bundles"
  type        = string
  default     = "medium_2_0"
}

variable "availability_zone" {
  description = "Specific availability zone for the Lightsail instance (defaults to region + 'a')"
  type        = string
  default     = ""
}

variable "key_pair_name" {
  description = "Optional Lightsail key pair name for SSH access"
  type        = string
  default     = ""
}

variable "enable_lightsail_lb" {
  description = "Whether to create a Lightsail load balancer in front of the instance"
  type        = bool
  default     = true
}

variable "lb_health_check_path" {
  description = "Path the Lightsail LB should use for HTTP health checks"
  type        = string
  default     = "/api/health"
}

variable "shared_vpc_name" {
  description = "Name tag of the shared VPC created in pratejra-automation-hub"
  type        = string
  default     = "metacogna-automation-vpc"
}

variable "shared_public_subnet_tag" {
  description = "Tag applied to shared public subnets (Type=public by default)"
  type        = string
  default     = "public"
}

variable "shared_alb_name" {
  description = "Existing Application Load Balancer name to reference (optional)"
  type        = string
  default     = ""
}

variable "shared_lightsail_sg_name" {
  description = "Security group name-tag for the Lightsail SG managed in the automation project"
  type        = string
  default     = "metacogna-lightsail-sg"
}

variable "backend_env_file" {
  description = "Path to the backend environment file (will be rendered on the host). Leave empty to skip"
  type        = string
  default     = ""
}

variable "frontend_env_file" {
  description = "Path to the frontend environment file (will be rendered on the host). Leave empty to skip"
  type        = string
  default     = ""
}

variable "default_tags" {
  description = "Base tag map applied to every resource"
  type        = map(string)
  default = {
    Owner = "metacogna"
  }
}
