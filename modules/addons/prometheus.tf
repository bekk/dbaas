resource "kubernetes_namespace_v1" "monitoring" {
  metadata {
    name = "monitoring"
  }
}

resource "helm_release" "kube_prometheus_stack" {
  name       = "kube-prometheus-stack"
  repository = "oci://ghcr.io/prometheus-community/charts"
  chart      = "kube-prometheus-stack"
  version    = "84.3.0"
  namespace  = kubernetes_namespace_v1.monitoring.metadata[0].name

  atomic          = true
  cleanup_on_fail = true
  wait            = true

  values = [
    yamlencode({
      alertmanager = {
        ingress = {
          enabled = false
        }
        service = {
          type = "ClusterIP"
        }
      }

      grafana = {
        # Obviously not great for security
        adminPassword = "bekk"
        ingress = {
          enabled = false
        }
        service = {
          type = "ClusterIP"
        }
      }

      prometheus = {
        ingress = {
          enabled = false
        }
        service = {
          type = "ClusterIP"
        }
      }

      prometheusOperator = {
        service = {
          type = "ClusterIP"
        }
      }
    })
  ]
}
