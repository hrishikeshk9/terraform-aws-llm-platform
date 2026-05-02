variable "namespace" {
  type    = string
  default = "monitoring"
}

variable "prometheus_retention_days" {
  type    = number
  default = 15
  description = "How long Prometheus retains data locally before remote_write takes over."
}

variable "remote_write_url" {
  type    = string
  default = ""
  description = "Thanos or Cortex remote_write endpoint for long-term retention. Leave empty for local only."
}

variable "grafana_admin_password" {
  type        = string
  sensitive   = true
  description = "Grafana admin password. Store in AWS Secrets Manager and inject at apply time."
}

variable "tags" {
  type    = map(string)
  default = {}
}
