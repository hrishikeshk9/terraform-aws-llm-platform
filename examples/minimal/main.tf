# Minimal example: single-AZ, CPU-only, no observability.
# For local testing and CI validation of module structure.
# NOT suitable for production — use examples/production/ instead.

terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "networking" {
  source       = "../../modules/networking"
  cluster_name = "llm-platform-minimal"
  vpc_cidr     = "10.0.0.0/16"

  availability_zones   = ["us-east-1a"]   # Single AZ — no HA, for dev only
  public_subnet_cidrs  = ["10.0.0.0/24"]
  private_subnet_cidrs = ["10.0.16.0/20"]
  intra_subnet_cidrs   = ["10.0.64.0/24"]

  tags = { Environment = "minimal" }
}

module "s3_lakehouse" {
  source      = "../../modules/s3-lakehouse"
  name_prefix = "llm-platform-minimal"
  tags        = { Environment = "minimal" }
}

output "vpc_id" {
  value = module.networking.vpc_id
}

output "models_bucket" {
  value = module.s3_lakehouse.models_bucket_name
}
