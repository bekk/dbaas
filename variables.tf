variable "project_id" {
  type        = string
  description = "GCP Project ID"
}

variable "region" {
  type        = string
  description = "The region to create resources in"
  default     = "europe-north2"
}

variable "dns_name" {
  type        = string
  description = "The wildcard DNS name that points to the provisioned IP, e.g. 'pg.hostname.com' for provisioning 'my-instance.pg.hostname.com'"
}
