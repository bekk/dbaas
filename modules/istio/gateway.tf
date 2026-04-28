locals {
  infra_cm_name = "pg-infra"
}

resource "kubernetes_namespace_v1" "istio_gateways" {
  metadata {
    name = "istio-gateways"
  }
}

resource "kubernetes_config_map_v1" "pg_infra" {
  metadata {
    name      = local.infra_cm_name
    namespace = kubernetes_namespace_v1.istio_gateways.metadata[0].name
  }
  data = {
    deployment = <<-YAML
      spec:
        template:
          spec:
            containers:
            - name: istio-proxy
              resources:
                limits:
                  cpu: "2"
                  memory: 1Gi
                requests:
                  cpu: 100m
                  memory: 128Mi
    YAML

    service = <<-YAML
      metadata:
        annotations:
          cloud.google.com/l4-rbs: "enabled"
          networking.gke.io/load-balancer-ip-addresses: ${google_compute_address.ipv4.name}
      spec:
        type: LoadBalancer
    YAML

    horizontalPodAutoscaler = <<-YAML
      spec:
        minReplicas: 2
        maxReplicas: 5
        metrics:
        - type: Resource
          resource:
            name: cpu
            target:
              type: Utilization
              averageUtilization: 70
    YAML

    podDisruptionBudget = <<-YAML
      spec:
        minAvailable: 50%
    YAML
  }
}

resource "kubectl_manifest" "gateway" {
  yaml_body = yamlencode({
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "Gateway"
    metadata = {
      name      = "pg"
      namespace = kubernetes_namespace_v1.istio_gateways.metadata[0].name
    }

    spec = {
      gatewayClassName = "istio"
      infrastructure = {
        parametersRef = {
          group = ""
          kind  = "ConfigMap"
          name  = kubernetes_config_map_v1.pg_infra.metadata[0].name
        }
      }
      listeners = [
        // ACME HTTP-01 validation (DNS would be better)
        {
          name     = "http"
          port     = 80
          protocol = "HTTP"
          hostname = "*.pg.bekk.evenh.net"
          allowedRoutes = {
            namespaces = {
              from = "All"
            }
          }
        },
        // DB traffic
        {
          name     = "pg"
          port     = 5432
          protocol = "TLS"
          hostname = "*.pg.bekk.evenh.net"
          tls = {
            mode = "Passthrough"
          }
          allowedRoutes = {
            namespaces = {
              from = "All"
            }
          }
        }
      ]
    }
  })

  server_side_apply = true
  wait              = true

  depends_on = [
    kubernetes_config_map_v1.pg_infra,
    kubectl_manifest.gateway_api_crds_install,
  ]
}
