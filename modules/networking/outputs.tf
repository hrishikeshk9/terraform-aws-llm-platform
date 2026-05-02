output "vpc_id" {
  value       = module.vpc.vpc_id
  description = "VPC ID"
}

output "private_subnet_ids" {
  value       = module.vpc.private_subnets
  description = "Private subnet IDs for EKS node groups."
}

output "public_subnet_ids" {
  value       = module.vpc.public_subnets
  description = "Public subnet IDs for load balancers."
}

output "intra_subnet_ids" {
  value       = module.vpc.intra_subnets
  description = "Intra (isolated) subnet IDs with no internet egress."
}
