variable "elasticsearch_endpoint" {
  description = "Elasticsearch HTTPS endpoint."
  type        = string
  default     = "https://elastic.home.lab"
}

variable "elasticsearch_username" {
  description = "Elasticsearch administrative username used by Terraform."
  type        = string
  default     = "elastic"
}

variable "elasticsearch_password" {
  description = "Elasticsearch password. Supply through TF_VAR_elasticsearch_password."
  type        = string
  sensitive   = true
}

variable "elasticsearch_ca_file" {
  description = "CA certificate used to validate the Elasticsearch HTTPS endpoint."
  type        = string
  default     = "/etc/home-lab-pki/ca/home-lab-ca.crt"
}

variable "repository_name" {
  description = "Elasticsearch snapshot repository name."
  type        = string
  default     = "lab-s3-repository"
}

variable "s3_endpoint" {
  description = "Full HTTPS SeaweedFS/FlashBlade S3-compatible endpoint URL."
  type        = string
  default     = "https://s3.home.lab:8333"

  validation {
    condition     = startswith(var.s3_endpoint, "https://")
    error_message = "s3_endpoint must use HTTPS."
  }
}

variable "s3_bucket" {
  description = "S3 bucket used for Elasticsearch snapshots."
  type        = string
  default     = "elasticsearch-lab-backups"
}

variable "s3_base_path" {
  description = "Base path inside the S3 bucket."
  type        = string
  default     = "elasticsearch-lab"
}

variable "slm_schedule" {
  description = "Elasticsearch SLM cron schedule."
  type        = string
  default     = "0 0/15 * * * ?"
}

variable "slm_expire_after" {
  description = "Snapshot retention period."
  type        = string
  default     = "1d"
}

variable "slm_min_count" {
  description = "Minimum number of snapshots retained."
  type        = number
  default     = 4
}

variable "slm_max_count" {
  description = "Maximum number of snapshots retained."
  type        = number
  default     = 96
}