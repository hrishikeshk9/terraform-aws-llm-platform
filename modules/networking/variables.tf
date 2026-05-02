variable "cluster_name" {
  type        = string
  description = "EKS cluster name. Used to tag subnets for Karpenter and EKS ALB controller discovery."
}

variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "CIDR block for the VPC."
}

variable "availability_zones" {
  type        = list(string)
  description = "List of availability zones. Should be exactly 3 for HA."
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.16.0/20", "10.0.32.0/20", "10.0.48.0/20"]
}

variable "intra_subnet_cidrs" {
  type        = list(string)
  default     = ["10.0.64.0/24", "10.0.65.0/24", "10.0.66.0/24"]
  description = "Subnets with no internet or NAT egress. Used for model storage endpoints."
}

variable "tags" {
  type    = map(string)
  default = {}
}
