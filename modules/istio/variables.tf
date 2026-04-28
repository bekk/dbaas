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
