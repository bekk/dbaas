locals {
  network_name                  = "dbaas"
  subnetwork_name               = "${var.region}-01"
  pods_secondary_range_name     = "${local.subnetwork_name}-gke-pods"
  services_secondary_range_name = "${local.subnetwork_name}-gke-services"
}

// VPC + subnet
resource "google_compute_network" "vpc" {
  project                 = var.project_id
  name                    = local.network_name
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
}

resource "google_compute_subnetwork" "gke" {
  project                  = var.project_id
  name                     = local.subnetwork_name
  ip_cidr_range            = "10.0.0.0/20"
  region                   = var.region
  network                  = google_compute_network.vpc.id
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = local.pods_secondary_range_name
    ip_cidr_range = "10.4.0.0/14"
  }

  secondary_ip_range {
    range_name    = local.services_secondary_range_name
    ip_cidr_range = "10.8.0.0/20"
  }
}

resource "google_compute_router" "gke" {
  project = var.project_id
  name    = "${local.network_name}-router"
  region  = var.region
  network = google_compute_network.vpc.id
}

resource "google_compute_router_nat" "gke" {
  project                            = var.project_id
  name                               = "${local.network_name}-nat"
  router                             = google_compute_router.gke.name
  region                             = google_compute_router.gke.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.gke.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  log_config {
    enable = false
    filter = "ERRORS_ONLY"
  }
}
