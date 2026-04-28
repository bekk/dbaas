resource "google_compute_address" "ipv4" {
  project      = var.project_id
  name         = "external-ipv4"
  address_type = "EXTERNAL"
  region       = var.region

  lifecycle {
    create_before_destroy = true
  }
}
