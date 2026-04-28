resource "kubectl_manifest" "ingress" {
  yaml_body = yamlencode({
    apiVersion = "gateway.networking.k8s.io/v1alpha2"
    kind       = "TLSRoute"
    metadata = {
      name      = var.name
      namespace = kubernetes_namespace_v1.this.metadata[0].name
    }
    spec = {
      parentRefs = [
        {
          name        = "pg"
          namespace   = "istio-gateways"
          sectionName = "pg"
        }
      ]
      hostnames = [local.hostname]
      rules = [
        {
          backendRefs = [
            {
              name = "${var.name}-rw"
              port = 5432
            }
          ]
        },
      ]
    }
  })

  server_side_apply = true
  wait              = true
}
