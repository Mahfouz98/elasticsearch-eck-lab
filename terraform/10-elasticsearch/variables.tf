variable "kubeconfig_path" {
  type    = string
  default = "/etc/rancher/k3s/k3s.yaml"
}
variable "namespace" {
  type    = string
  default = "elasticsearch"
}
variable "cluster_name" {
  type    = string
  default = "lab-es"
}
variable "elasticsearch_version" {
  type    = string
  default = "9.5.0"
}
variable "eck_elasticsearch_chart_version" {
  type    = string
  default = "0.19.1"
}
variable "pvc_size" {
  type    = string
  default = "5Gi"
}
variable "s3_endpoint" {
  description = "S3-compatible endpoint used by Elasticsearch"
  type        = string

  validation {
    condition     = can(regex("^https?://", var.s3_endpoint))
    error_message = "s3_endpoint must start with http:// or https://."
  }
}
variable "s3_access_key" {
  type      = string
  sensitive = true
}
variable "s3_secret_key" {
  type      = string
  sensitive = true
}
variable "home_lab_ca_path" {
  description = "Home Lab root CA certificate"
  type        = string
  default     = "/etc/home-lab-pki/ca/home-lab-ca.crt"
}

variable "elastic_tls_cert_path" {
  description = "elastic.home.lab certificate"
  type        = string
  default     = "/etc/home-lab-pki/certs/elastic.home.lab.crt"
}

variable "elastic_tls_key_path" {
  description = "elastic.home.lab private key"
  type        = string
  default     = "/etc/home-lab-pki/private/elastic.home.lab.key"
}
variable "s3_host_ip" {
  description = "IP address used by Elasticsearch pods to resolve s3.home.lab"
  type        = string
  default     = "192.168.100.22"
}
variable "elasticsearch_truststore_path" {
  description = "JVM truststore containing the Home Lab CA"
  type        = string
  default     = "/etc/home-lab-pki/certs/elasticsearch-cacerts"
}