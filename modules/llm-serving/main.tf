# LLM serving stack: vLLM on GPU nodes + HPA.
#
# Deploys vLLM via Helm (ray-project/kuberay-operator + vllm chart).
# NodeSelector + Toleration routes pods to the serving-gpu NodePool
# (on-demand g5.12xlarge with dedicated=serving:NoSchedule taint).
#
# HPA on custom metrics (GPU utilization from DCGM, queue depth from Prometheus):
#   - Scale up when GPU util > 70% or queue_depth > 10
#   - Scale down (conservative): stabilization window 5 minutes to avoid
#     cold-start churn on bursty traffic

resource "helm_release" "vllm" {
  name             = "vllm"
  repository       = "https://vllm-project.github.io/vllm-helm"
  chart            = "vllm"
  version          = "0.5.0"
  namespace        = var.namespace
  create_namespace = true
  wait             = true
  timeout          = 900  # Model download can take several minutes

  values = [
    yamlencode({
      model = {
        name     = var.model_name
        revision = var.model_revision
        dtype    = "bfloat16"
      }
      replicaCount = var.min_replicas
      resources = {
        limits = {
          "nvidia.com/gpu" = var.gpus_per_replica
          memory           = "${var.memory_gb}Gi"
        }
        requests = {
          "nvidia.com/gpu" = var.gpus_per_replica
          memory           = "${var.memory_gb}Gi"
          cpu              = var.cpu_request
        }
      }
      nodeSelector = { "workload-type" = "serving" }
      tolerations = [{
        key      = "dedicated"
        operator = "Equal"
        value    = "serving"
        effect   = "NoSchedule"
      }]
      env = {
        VLLM_TENSOR_PARALLEL_SIZE   = tostring(var.gpus_per_replica)
        VLLM_MAX_MODEL_LEN          = tostring(var.max_model_len)
        VLLM_GPU_MEMORY_UTILIZATION = "0.90"
      }
      serviceMonitor = {
        enabled = true
        labels  = { release = "kube-prometheus-stack" }
      }
    })
  ]
}

# HPA on custom metrics (GPU utilization and queue depth)
resource "kubernetes_horizontal_pod_autoscaler_v2" "vllm" {
  metadata {
    name      = "vllm"
    namespace = var.namespace
  }

  spec {
    scale_target_ref {
      api_version = "apps/v1"
      kind        = "Deployment"
      name        = "vllm"
    }

    min_replicas = var.min_replicas
    max_replicas = var.max_replicas

    metric {
      type = "External"
      external {
        metric {
          name = "vllm_queue_depth"
          selector {
            match_labels = { deployment = "vllm" }
          }
        }
        target {
          type  = "AverageValue"
          average_value = "10"  # Scale up when average queue > 10 requests
        }
      }
    }

    metric {
      type = "External"
      external {
        metric {
          name = "dcgm_fi_dev_gpu_util"
          selector {
            match_labels = { deployment = "vllm" }
          }
        }
        target {
          type          = "AverageValue"
          average_value = "70"
        }
      }
    }

    behavior {
      scale_down {
        stabilization_window_seconds = 300  # 5 min — avoid cold-start churn
        select_policy                = "Min"
        policy {
          period_seconds = 60
          type           = "Pods"
          value          = 1
        }
      }
      scale_up {
        stabilization_window_seconds = 30
        select_policy                = "Max"
        policy {
          period_seconds = 30
          type           = "Pods"
          value          = 2
        }
      }
    }
  }
}

# PodDisruptionBudget: at least 1 replica available during node drain / upgrades
resource "kubernetes_pod_disruption_budget_v1" "vllm" {
  metadata {
    name      = "vllm"
    namespace = var.namespace
  }

  spec {
    min_available = 1
    selector {
      match_labels = { app = "vllm" }
    }
  }
}
