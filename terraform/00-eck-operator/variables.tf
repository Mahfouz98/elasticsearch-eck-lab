variable "kubeconfig_path" {
  type    = string
  default = "/etc/rancher/k3s/k3s.yaml"
}
variable "operator_namespace" {
  type    = string
  default = "elastic-system"
}
variable "managed_namespace" {
  type    = string
  default = "elasticsearch"
}
variable "eck_operator_chart_version" {
  type    = string
  default = "3.2.0"
}
