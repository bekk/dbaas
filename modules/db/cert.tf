locals {
  serving_cert_name = "serving"
  hostname          = "${var.name}.pg.bekk.evenh.net"
}

data "http" "isrg_root_x1" {
  url = "https://letsencrypt.org/certs/isrgrootx1.pem"
}

// Should preferably be done in some other way, e.g. ExternalSecret
resource "kubernetes_secret_v1" "lets_encrypt_ca" {
  metadata {
    name      = "lets-encrypt-ca"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }

  type = "Opaque"

  data = {
    "ca.crt" = data.http.isrg_root_x1.response_body
  }
}

// Serving cert
resource "kubectl_manifest" "serving" {
  yaml_body = yamlencode({
    apiVersion = "cert-manager.io/v1"
    kind       = "Certificate"
    metadata = {
      name      = "serving"
      namespace = kubernetes_namespace_v1.this.metadata[0].name
    }
    spec = {
      secretName = local.serving_cert_name
      issuerRef = {
        group = "cert-manager.io"
        kind  = "ClusterIssuer"
        name  = "letsencrypt-prod"
      }
      dnsNames = [local.hostname]
      privateKey = {
        rotationPolicy = "Always"
      }
    }
  })

  server_side_apply = true
  wait              = true
}

// Wait for the cert to be available
data "kubernetes_secret_v1" "serving" {
  metadata {
    namespace = kubernetes_namespace_v1.this.metadata[0].name
    name      = local.serving_cert_name
  }


  depends_on = [kubectl_manifest.serving]
}
