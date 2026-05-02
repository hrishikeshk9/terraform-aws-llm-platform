# Observability stack: Prometheus + Grafana on EKS.
#
# Deployed via kube-prometheus-stack Helm chart which bundles:
#   - Prometheus Operator (manages Prometheus + Alertmanager CRDs)
#   - Grafana with pre-built dashboards
#   - Node Exporter (host-level metrics)
#   - kube-state-metrics (Kubernetes object metrics)
#
# LLM-specific custom dashboards are mounted via ConfigMaps (provisioned below).
# Prometheus remote_write to Thanos or Cortex for long-term retention is
# configured in var.remote_write_url — leave empty for local-only.

resource "helm_release" "kube_prometheus_stack" {
  name             = "kube-prometheus-stack"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = "58.5.3"
  namespace        = var.namespace
  create_namespace = true
  wait             = true
  timeout          = 600

  values = [
    yamlencode({
      prometheus = {
        prometheusSpec = {
          retention             = "${var.prometheus_retention_days}d"
          retentionSize         = "40GB"
          storageSpec = {
            volumeClaimTemplate = {
              spec = {
                storageClassName = "gp3"
                accessModes      = ["ReadWriteOnce"]
                resources        = { requests = { storage = "50Gi" } }
              }
            }
          }
          remoteWrite = var.remote_write_url != "" ? [{
            url = var.remote_write_url
          }] : []
          additionalScrapeConfigs = [
            {
              job_name = "vllm-serving"
              static_configs = [{ targets = ["vllm-serving.llm-serving:8000"] }]
            },
            {
              job_name = "twin-agent"
              static_configs = [{ targets = ["twin-agent.digital-twin:8000"] }]
            },
          ]
        }
      }
      grafana = {
        adminPassword = var.grafana_admin_password
        persistence = {
          enabled          = true
          storageClassName = "gp3"
          size             = "10Gi"
        }
        dashboardProviders = {
          "dashboardproviders.yaml" = {
            apiVersion = 1
            providers  = [{
              name            = "llm-platform"
              orgId           = 1
              folder          = "LLM Platform"
              type            = "file"
              disableDeletion = true
              options         = { path = "/var/lib/grafana/dashboards/llm-platform" }
            }]
          }
        }
        dashboardsConfigMaps = {
          llm-platform = "grafana-llm-dashboards"
        }
      }
      alertmanager = {
        alertmanagerSpec = {
          storage = {
            volumeClaimTemplate = {
              spec = {
                storageClassName = "gp3"
                accessModes      = ["ReadWriteOnce"]
                resources        = { requests = { storage = "5Gi" } }
              }
            }
          }
        }
      }
    })
  ]
}

resource "kubernetes_config_map" "grafana_dashboards" {
  metadata {
    name      = "grafana-llm-dashboards"
    namespace = var.namespace
    labels = {
      grafana_dashboard = "1"
    }
  }

  data = {
    "llm-cost.json"     = file("${path.module}/dashboards/llm-cost.json")
    "llm-latency.json"  = file("${path.module}/dashboards/llm-latency.json")
    "gpu-utilization.json" = file("${path.module}/dashboards/gpu-utilization.json")
  }
}
