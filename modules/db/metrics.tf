resource "kubectl_manifest" "metrics" {
  yaml_body = yamlencode({
    apiVersion = "monitoring.coreos.com/v1"
    kind       = "PodMonitor"
    metadata = {
      name      = var.name
      namespace = kubernetes_namespace_v1.this.metadata[0].name
      labels = {
        release = "kube-prometheus-stack"
      }
    }
    spec = {
      selector = {
        matchLabels = {
          "cnpg.io/cluster" = var.name
        }
      }
      podMetricsEndpoints = [
        {
          port = "metrics"
        }
      ]
    }
  })

  server_side_apply = true
  wait              = true
}
