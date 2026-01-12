locals {
  project_slug      = "${var.project_name}-${var.environment}"
  az                = var.availability_zone != "" ? var.availability_zone : "${var.aws_region}a"
  backend_env       = var.backend_env_file != "" ? trimspace(file(var.backend_env_file)) : ""
  frontend_env      = var.frontend_env_file != "" ? trimspace(file(var.frontend_env_file)) : ""
  instance_name     = "${local.project_slug}-lightsail"
  lightsail_lb_name = "${local.project_slug}-lb"
}

data "aws_vpc" "shared" {
  filter {
    name   = "tag:Name"
    values = [var.shared_vpc_name]
  }
}

data "aws_subnets" "public" {
  filter {
    name   = "tag:Type"
    values = [var.shared_public_subnet_tag]
  }

  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.shared.id]
  }
}

data "aws_security_group" "lightsail" {
  filter {
    name   = "tag:Name"
    values = [var.shared_lightsail_sg_name]
  }

  vpc_id = data.aws_vpc.shared.id
}

data "aws_lb" "shared" {
  count = var.shared_alb_name == "" ? 0 : 1
  name  = var.shared_alb_name
}

resource "aws_lightsail_static_ip" "app" {
  name = "${local.project_slug}-static-ip"
}

resource "aws_lightsail_instance" "app" {
  name              = local.instance_name
  availability_zone = local.az
  blueprint_id      = var.lightsail_blueprint_id
  bundle_id         = var.lightsail_bundle_id
  key_pair_name     = var.key_pair_name == "" ? null : var.key_pair_name

  tags = {
    Name        = local.instance_name
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }

  user_data = templatefile("${path.module}/templates/user_data.sh.tpl", {
    git_repository = var.git_repository
    git_branch     = var.git_branch
    project_slug   = local.project_slug
    backend_env    = local.backend_env
    frontend_env   = local.frontend_env
  })
}

resource "aws_lightsail_instance_public_ports" "app" {
  instance_name = aws_lightsail_instance.app.name

  port_info {
    protocol  = "tcp"
    from_port = 22
    to_port   = 22
  }

  port_info {
    protocol  = "tcp"
    from_port = 80
    to_port   = 80
  }

  port_info {
    protocol  = "tcp"
    from_port = 443
    to_port   = 443
  }
}

resource "aws_lightsail_static_ip_attachment" "app" {
  static_ip_name = aws_lightsail_static_ip.app.id
  instance_name  = aws_lightsail_instance.app.id
}

resource "aws_lightsail_lb" "app" {
  count             = var.enable_lightsail_lb ? 1 : 0
  name              = local.lightsail_lb_name
  health_check_path = var.lb_health_check_path
  instance_port     = 80

  tags = {
    Name        = local.lightsail_lb_name
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

resource "aws_lightsail_lb_attachment" "app" {
  count        = var.enable_lightsail_lb ? 1 : 0
  lb_name      = aws_lightsail_lb.app[0].name
  instance_name = aws_lightsail_instance.app.name
}
