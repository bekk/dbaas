data "google_client_config" "default" {}

terraform {
  required_version = ">= 1.14.9"

  backend "gcs" {
    bucket = "dbaas-tf"
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "7.30.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "3.1.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "3.1.1"
    }
    http = {
      source  = "hashicorp/http"
      version = "3.5.0"
    }
    kubectl = {
      source  = "gavinbunney/kubectl"
      version = "1.19.0"
    }
  }
}

provider "google" {
  project = "platform-engineering-25-26"
}

provider "kubernetes" {
  host                   = "https://${module.gcp.gke_endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(module.gcp.gke_ca_certificate)
}


provider "helm" {
  kubernetes = {
    host                   = "https://${module.gcp.gke_endpoint}"
    token                  = data.google_client_config.default.access_token
    cluster_ca_certificate = base64decode(module.gcp.gke_ca_certificate)
  }
}

provider "kubectl" {
  host                   = "https://${module.gcp.gke_endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(module.gcp.gke_ca_certificate)
  load_config_file       = false
}
