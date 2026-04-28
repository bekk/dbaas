locals {
  gke_node_zones = ["${var.region}-a", "${var.region}-b", "${var.region}-c"]
}

module "gke" {
  source              = "terraform-google-modules/kubernetes-engine/google//modules/private-cluster"
  version             = "44.0.0"
  project_id          = var.project_id
  name                = var.cluster_name
  region              = var.region
  deletion_protection = false

  // Networking
  network                                  = google_compute_network.vpc.name
  subnetwork                               = google_compute_subnetwork.gke.name
  ip_range_pods                            = local.pods_secondary_range_name
  ip_range_services                        = local.services_secondary_range_name
  datapath_provider                        = "ADVANCED_DATAPATH"
  enable_private_endpoint                  = false
  enable_private_nodes                     = true
  master_authorized_networks               = []
  enable_cilium_clusterwide_network_policy = true

  // Addons
  http_load_balancing        = true
  horizontal_pod_autoscaling = true
  filestore_csi_driver       = false
  dns_cache                  = true
  gateway_api_channel        = "CHANNEL_DISABLED" // We provide experimental CRDs ourselves

  // Observability
  logging_service    = "none"
  monitoring_service = "none"

  // Automated upgrades
  maintenance_recurrence = "FREQ=WEEKLY;BYDAY=SA,SU"
  maintenance_start_time = "1970-01-01T22:00:00Z"
  maintenance_end_time   = "1970-01-02T06:00:00Z"

  // Autoscaling
  cluster_autoscaling = {
    enabled             = false
    autoscaling_profile = "OPTIMIZE_UTILIZATION"

    auto_repair   = true
    auto_upgrade  = true
    gpu_resources = []
  }

  // Node pools
  remove_default_node_pool = true
  node_pools = [
    {
      name               = "spot"
      machine_type       = "n4-standard-8"
      node_locations     = join(",", local.gke_node_zones)
      min_count          = 1
      max_count          = 2
      location_policy    = "ANY"
      local_ssd_count    = 0
      spot               = true
      preemptible        = false
      disk_size_gb       = 50
      disk_type          = "hyperdisk-balanced"
      image_type         = "COS_CONTAINERD"
      enable_gcfs        = false
      enable_gvnic       = true
      logging_variant    = "DEFAULT"
      auto_repair        = true
      auto_upgrade       = true
      initial_node_count = 1
    },
  ]

  node_pools_oauth_scopes = {
    all = [
      "https://www.googleapis.com/auth/devstorage.read_only",
      "https://www.googleapis.com/auth/monitoring.write",
    ]
  }

  node_pools_labels = {
    all = {}

    spot = {
      machine-family = "n4"
      provisioning   = "spot"
    }
  }

  node_pools_metadata = {
    all = {}
  }

  node_pools_taints = {
    all = []
  }

  node_pools_tags = {
    all = []

    spot = [
      "gke-spot",
      "gke-n4",
    ]
  }
}
