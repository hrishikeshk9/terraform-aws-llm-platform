variable "namespace" {
  type    = string
  default = "llm-serving"
}

variable "model_name" {
  type        = string
  description = "HuggingFace model name or S3 URI. e.g. meta-llama/Meta-Llama-3-8B-Instruct"
}

variable "model_revision" {
  type    = string
  default = "main"
}

variable "gpus_per_replica" {
  type    = number
  default = 4
  description = "Number of GPUs per vLLM replica for tensor parallelism."
}

variable "memory_gb" {
  type    = number
  default = 96
  description = "GPU memory limit per replica in GB."
}

variable "cpu_request" {
  type    = string
  default = "8"
}

variable "max_model_len" {
  type    = number
  default = 8192
  description = "Maximum context length for vLLM (controls KV cache allocation)."
}

variable "min_replicas" {
  type    = number
  default = 1
}

variable "max_replicas" {
  type    = number
  default = 8
}

variable "tags" {
  type    = map(string)
  default = {}
}
