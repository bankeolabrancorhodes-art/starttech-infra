output "vpc_id" {
  value = module.networking.vpc_id
}

output "public_subnet_ids" {
  value = module.networking.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.networking.private_subnet_ids
}

output "eks_cluster_name" {
  value = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "frontend_bucket_name" {
  value = module.storage.frontend_bucket_name
}

output "ecr_repository_url" {
  value = module.storage.ecr_repository_url
}

output "redis_endpoint" {
  value = module.database.redis_endpoint
}

output "redis_port" {
  value = module.database.redis_port
}

output "alb_dns_name" {
  value = module.load_balancer.alb_dns_name
}

output "cloudfront_domain_name" {
  value = module.cdn.cloudfront_domain_name
}

output "cloudfront_distribution_id" {
  value = module.cdn.cloudfront_distribution_id
}
