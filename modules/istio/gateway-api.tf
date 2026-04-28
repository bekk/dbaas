data "http" "gateway_api_crds" {
  # Istio 1.29.2 ignores TLSRoute from Gateway API v1.4.1.
  url = "https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.4.0/experimental-install.yaml"
}

data "kubectl_file_documents" "gateway_api_crds_docs" {
  content = data.http.gateway_api_crds.response_body
}

resource "kubectl_manifest" "gateway_api_crds_install" {
  for_each = data.kubectl_file_documents.gateway_api_crds_docs.manifests

  yaml_body = each.value

  server_side_apply = true
  force_conflicts   = true
  wait              = true
}
