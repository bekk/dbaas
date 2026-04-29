variable "project_id" {
  type        = string
  description = "GCP Project ID"
}

variable "region" {
  type        = string
  description = "The region to create regional load balancer resources in."
}

variable "istio_version" {
  type        = string
  description = "Istio Helm chart version to install."
  default     = "1.29.2"
}

variable "dns_name" {
  type        = string
  description = "The wildcard DNS name that points to the provisioned IP, e.g. 'pg.hostname.com' for provisioning 'my-instance.pg.hostname.com'"
}
