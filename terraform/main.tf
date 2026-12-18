terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.80, < 7.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

module "networking" {
  source = "./modules/networking"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  enable_nat_gateway   = var.enable_nat_gateway
}

module "eks" {
  source = "./modules/eks"

  project_name       = var.project_name
  cluster_version    = var.eks_cluster_version
  private_subnet_ids = module.networking.private_subnet_ids
}

module "storage" {
  source = "./modules/storage"

  project_name  = var.project_name
  bucket_suffix = var.bucket_suffix
}

module "database" {
  source = "./modules/database"

  project_name          = var.project_name
  private_subnet_ids    = module.networking.private_subnet_ids
  eks_security_group_id = module.eks.cluster_security_group_id
}

module "load_balancer" {
  source = "./modules/load-balancer"

  project_name        = var.project_name
  vpc_id              = module.networking.vpc_id
  public_subnet_ids   = module.networking.public_subnet_ids
  node_group_asg_name = module.eks.node_group_asg_name
}

module "cdn" {
  source = "./modules/cdn"

  project_name                         = var.project_name
  frontend_bucket_name                 = module.storage.frontend_bucket_name
  frontend_bucket_regional_domain_name = module.storage.frontend_bucket_regional_domain_name
  frontend_bucket_arn                  = module.storage.frontend_bucket_arn
  alb_domain_name                      = module.load_balancer.alb_dns_name
}

resource "aws_security_group_rule" "alb_to_eks_nodes" {
  description              = "Allow ALB traffic to EKS NodePort."
  type                     = "ingress"
  from_port                = 30080
  to_port                  = 30080
  protocol                 = "tcp"
  security_group_id        = module.eks.cluster_security_group_id
  source_security_group_id = module.load_balancer.alb_security_group_id
}
