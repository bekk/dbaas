resource "kubernetes_namespace_v1" "cloudnative_pg" {
  metadata {
    name = "cnpg-system"
  }
}

resource "helm_release" "cloudnative_pg" {
  name       = "cloudnative-pg"
  repository = "https://cloudnative-pg.github.io/charts"
  chart      = "cloudnative-pg"
  version    = "0.28.0"
  namespace  = kubernetes_namespace_v1.cloudnative_pg.metadata[0].name

  atomic          = true
  cleanup_on_fail = true
  wait            = true

  values = [
    yamlencode({
      monitoring = {
        podMonitorEnabled = true
        podMonitorAdditionalLabels = {
          release = helm_release.kube_prometheus_stack.name
        }
        grafanaDashboard = {
          create    = true
          namespace = kubernetes_namespace_v1.monitoring.metadata[0].name
          labels = {
            grafana_dashboard = "1"
          }
        }
      }
    })
  ]

  depends_on = [
    helm_release.kube_prometheus_stack,
  ]
}
