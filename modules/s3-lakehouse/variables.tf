variable "name_prefix" {
  type        = string
  description = "Prefix for all bucket names. Typically the cluster or environment name."
}

variable "enable_mfa_delete" {
  type        = bool
  default     = false
  description = "Enable MFA delete on the models bucket. Requires MFA to delete object versions. Set true in production."
}

variable "kms_key_arn" {
  type        = string
  default     = ""
  description = "KMS key ARN for SSE-KMS encryption. Leave empty to use SSE-S3 (AES256)."
}

variable "tags" {
  type    = map(string)
  default = {}
}
