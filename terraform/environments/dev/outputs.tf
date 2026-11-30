output "vpc_id" {
  value       = module.vpc.vpc_id
  description = "VPC identifier"
}

output "public_subnet_ids" {
  value       = module.vpc.public_subnet_ids
  description = "Public subnet IDs"
}

output "private_subnet_ids" {
  value       = module.vpc.private_subnet_ids
  description = "Private subnet IDs used by EKS"
}

output "cluster_name" {
  value       = module.eks.cluster_name
  description = "EKS cluster name"
}

output "cluster_endpoint" {
  value       = module.eks.cluster_endpoint
  description = "EKS API endpoint"
  sensitive   = true
}

output "ecr_repository_url" {
  value       = module.ecr.repository_url
  description = "ECR repository URL for the sample application"
}
