resource "kubernetes_manifest" "instance" {
  manifest = {
    apiVersion = "postgresql.cnpg.io/v1"
    kind       = "Cluster"
    metadata = {
      name      = var.name
      namespace = kubernetes_namespace_v1.this.metadata[0].name
    }
    spec = {
      instances = var.ha ? 2 : 1
      storage = {
        size         = var.disk_size
        storageClass = var.disk_type
      }
      certificates = {
        serverCASecret  = kubernetes_secret_v1.lets_encrypt_ca.metadata[0].name
        serverTLSSecret = data.kubernetes_secret_v1.serving.metadata[0].name
      }
    }
  }

  wait {
    condition {
      type   = "Ready"
      status = "True"
    }
  }

  timeouts {
    create = "15m"
    update = "15m"
  }
}

data "kubernetes_secret_v1" "creds" {
  metadata {
    namespace = kubernetes_namespace_v1.this.metadata[0].name
    name      = "${var.name}-app"
  }

  depends_on = [kubernetes_manifest.instance]
}
