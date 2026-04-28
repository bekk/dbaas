locals {
  istio_namespace    = "istio-system"
  istio_repo         = "https://istio-release.storage.googleapis.com/charts"
  istio_cluster_name = "bekk-dbaas"
}

resource "kubernetes_namespace_v1" "istio_system" {
  metadata {
    name = local.istio_namespace
  }
}

resource "kubernetes_resource_quota_v1" "quota" {
  metadata {
    name      = "gcp-critical-pods"
    namespace = kubernetes_namespace_v1.istio_system.metadata[0].name
  }
  spec {
    hard = {
      pods = 1000
    }
    scope_selector {
      match_expression {
        operator   = "In"
        scope_name = "PriorityClass"
        values     = ["system-node-critical"]
      }
    }
  }
}

resource "helm_release" "istio_base" {
  name       = "istio-base"
  repository = local.istio_repo
  chart      = "base"
  namespace  = kubernetes_namespace_v1.istio_system.metadata[0].name
  version    = var.istio_version

  atomic          = true
  cleanup_on_fail = true
  wait            = true
}

resource "helm_release" "istiod" {
  name       = "istiod"
  repository = local.istio_repo
  chart      = "istiod"
  namespace  = kubernetes_namespace_v1.istio_system.metadata[0].name
  version    = var.istio_version

  atomic          = true
  cleanup_on_fail = true
  wait            = true

  values = [
    yamlencode({
      profile      = "ambient"
      autoscaleMin = 2
      replicaCount = 2
      meshConfig = {
        accessLogFile     = "/dev/stdout"
        accessLogEncoding = "JSON"
      }
      global = {
        logAsJson : true
        sts = {
          servicePort = 15463
        }
        multiCluster = {
          enabled     = true
          clusterName = local.istio_cluster_name
        }
        variant = "distroless"
        meshId  = "platform-engineering"
        network = "gcp"

      }
      pilot = {
        cni = {
          enabled = true
        }
        resources = {
          requests = {
            cpu    = "100m"
            memory = "128Mi"
          }
        }
        env = {
          PILOT_ENABLE_PROTOCOL_SNIFFING_FOR_INBOUND  = true
          PILOT_ENABLE_PROTOCOL_SNIFFING_FOR_OUTBOUND = true
          # Must be set for experimental Gateway API support (v1.4.0 TLSRoute)
          PILOT_ENABLE_ALPHA_GATEWAY_API = true
        }
      }
    })
  ]

  depends_on = [
    helm_release.istio_base,
    kubectl_manifest.gateway_api_crds_install,
  ]
}

resource "helm_release" "istio_cni" {
  name       = "istio-cni"
  repository = local.istio_repo
  chart      = "cni"
  namespace  = "kube-system"
  version    = var.istio_version

  atomic          = true
  cleanup_on_fail = true
  wait            = true

  values = [
    yamlencode({
      profile = "ambient"
      cni = {
        cniBinDir = "/home/kubernetes/bin"
      }
      repair = {
        deletePods = "true"
      }
    })
  ]

  depends_on = [
    helm_release.istiod,
  ]
}

resource "helm_release" "ztunnel" {
  name       = "ztunnel"
  repository = local.istio_repo
  chart      = "ztunnel"
  namespace  = kubernetes_namespace_v1.istio_system.metadata[0].name
  version    = var.istio_version

  atomic          = true
  cleanup_on_fail = true
  wait            = true

  values = [
    yamlencode({
      global = {
        logAsJson = true
        multiCluster = {
          clusterName = local.istio_cluster_name
        }
        variant = "distroless"
        meshId  = "platform-engineering"
        network = "gcp"
      }
    })
  ]

  depends_on = [
    helm_release.istio_cni,
    kubernetes_resource_quota_v1.quota
  ]
}
