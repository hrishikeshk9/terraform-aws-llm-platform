################################################################################
# Production LLM Platform
# Cost estimate: ~$3,200/month
# See: ../../docs/cost-estimate.md
################################################################################

terraform {
  required_version = ">= 1.6"

  backend "s3" {
    # Fill in your state bucket
    # bucket = "your-tfstate-bucket"
    # key    = "llm-platform/production/terraform.tfstate"
    # region = "us-east-1"
  }

  required_providers {
    aws  = { source = "hashicorp/aws", version = "~> 5.0" }
    helm = { source = "hashicorp/helm", version = "~> 2.0" }
  }
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = local.tags
  }
}

locals {
  tags = {
    Environment = "production"
    Project     = "llm-platform"
    ManagedBy   = "terraform"
  }
}

################################################################################
# Networking
################################################################################

module "networking" {
  source = "../../modules/networking"

  vpc_cidr             = "10.0.0.0/16"
  availability_zones   = ["${var.aws_region}a", "${var.aws_region}b", "${var.aws_region}c"]
  private_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  public_subnet_cidrs  = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]
  cluster_name         = var.cluster_name
  tags                 = local.tags
}

################################################################################
# IAM Permission Boundaries
################################################################################

module "iam_boundaries" {
  source = "../../modules/iam-boundaries"

  prefix            = var.cluster_name
  model_bucket_name = module.s3_lakehouse.model_bucket_name
  data_bucket_name  = module.s3_lakehouse.data_bucket_name
  tags              = local.tags
}

################################################################################
# S3 Lakehouse Layout
################################################################################

module "s3_lakehouse" {
  source = "../../modules/s3-lakehouse"

  prefix = var.cluster_name
  tags   = local.tags
}

################################################################################
# EKS + GPU Nodes
################################################################################

module "eks_gpu" {
  source = "../../modules/eks-gpu"

  cluster_name       = var.cluster_name
  kubernetes_version = "1.30"
  vpc_id             = module.networking.vpc_id
  private_subnet_ids = module.networking.private_subnet_ids
  public_endpoint    = false  # private control plane in production

  serving_instance_types = ["g5.12xlarge"]
  training_instance_types = ["g5.12xlarge", "p3.8xlarge"]
  max_serving_gpus  = 16
  max_training_gpus = 32

  tags = local.tags
}

################################################################################
# Observability Stack
################################################################################

module "observability" {
  source = "../../modules/observability"

  cluster_name       = var.cluster_name
  eks_oidc_provider  = module.eks_gpu.oidc_provider_arn
  grafana_admin_password = var.grafana_admin_password
  tags               = local.tags
}

################################################################################
# LLM Serving (vLLM)
################################################################################

module "llm_serving" {
  source = "../../modules/llm-serving"

  cluster_name       = var.cluster_name
  model_bucket_name  = module.s3_lakehouse.model_bucket_name
  serving_node_label = "workload-type=serving"
  replica_count      = 2
  tags               = local.tags
}
