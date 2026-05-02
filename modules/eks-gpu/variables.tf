variable "cluster_name" {
  type        = string
  description = "EKS cluster name"
}

variable "kubernetes_version" {
  type    = string
  default = "1.30"
}

variable "vpc_id" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "public_endpoint" {
  type        = bool
  default     = false
  description = "Expose EKS control plane publicly. False for production."
}

variable "karpenter_version" {
  type    = string
  default = "v0.37.0"
}

variable "serving_instance_types" {
  type        = list(string)
  default     = ["g5.12xlarge", "g5.48xlarge"]
  description = "GPU instance types for the LLM serving node pool (on-demand)"
}

variable "training_instance_types" {
  type        = list(string)
  default     = ["g5.12xlarge", "p3.8xlarge", "p3.16xlarge"]
  description = "GPU instance types for training (spot)"
}

variable "max_serving_gpus" {
  type        = number
  default     = 16
  description = "Maximum number of GPUs in the serving node pool"
}

variable "max_training_gpus" {
  type        = number
  default     = 32
  description = "Maximum number of GPUs in the training node pool"
}

variable "tags" {
  type    = map(string)
  default = {}
}
