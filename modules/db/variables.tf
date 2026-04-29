variable "name" {
  type        = string
  description = "Name of the database instance"
}

variable "ha" {
  type        = bool
  description = "Whether to enable HA (2 instances)"
  default     = true
}

variable "disk_size" {
  type        = string
  description = "The persistent storage size"
  default     = "4Gi" // Hyberdisk minimum, OK for a PoC
}

variable "disk_type" {
  type        = string
  description = "Name of StorageClass"
  default     = "dynamic-rwo" // Ensure Hyperdisk
}

variable "dns_name" {
  type        = string
  description = "The wildcard DNS name that points to the provisioned IP, e.g. 'pg.hostname.com' for provisioning 'my-instance.pg.hostname.com'"
}
