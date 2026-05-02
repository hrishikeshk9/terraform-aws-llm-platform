variable "cluster_name" {
  type    = string
  default = "llm-platform-prod"
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "model_name" {
  type        = string
  description = "HuggingFace model to serve. Requires HF_TOKEN if private."
  default     = "meta-llama/Meta-Llama-3-8B-Instruct"
}

variable "min_serving_replicas" {
  type    = number
  default = 2
}

variable "max_serving_replicas" {
  type    = number
  default = 16
}

variable "grafana_admin_password" {
  type      = string
  sensitive = true
}

variable "tags" {
  type = map(string)
  default = {
    Environment = "production"
    ManagedBy   = "terraform"
    Project     = "llm-platform"
  }
}
