resource "kubernetes_namespace_v1" "this" {
  metadata {
    name = "managed-db-${var.name}"
    labels = {
      "db.pe.bekk.no/managed"   = true
      "istio.io/dataplane-mode" = "ambient"
    }
  }
}
