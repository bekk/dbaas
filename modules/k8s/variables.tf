variable "cluster_name" {
  type        = string
  description = "Name of the K8s cluster"
}

variable "project_id" {
  type        = string
  description = "GCP Project ID"
}

variable "region" {
  type        = string
  description = "The region to create a Kubernetes cluster in"
  default     = "europe-north2"
}
