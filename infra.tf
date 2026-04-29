locals {
  name = "dbaas"
}

resource "google_project_service" "required" {
  for_each = toset([
    "compute.googleapis.com",
    "container.googleapis.com"
  ])
  service            = each.key
  project            = var.project_id
  disable_on_destroy = false
}

// Stand up an opinionated cluster
module "gcp" {
  source       = "./modules/k8s"
  project_id   = var.project_id
  region       = var.region
  cluster_name = local.name

  depends_on = [google_project_service.required]
}

// Ingress via Gateway API
module "istio" {
  source     = "./modules/istio"
  project_id = var.project_id
  region     = var.region
  dns_name   = var.dns_name

  depends_on = [module.gcp]
}

// Other addons
module "addons" {
  source = "./modules/addons"

  depends_on = [module.istio]
}
