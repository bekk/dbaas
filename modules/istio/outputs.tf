output "addresses" {
  value = {
    ipv4 = google_compute_address.ipv4.address
  }
}
