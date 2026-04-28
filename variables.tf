variable "project_id" {
  type        = string
  description = "GCP Project ID"
}

variable "region" {
  type        = string
  description = "The region to create resources in"
  default     = "europe-north2"
}
