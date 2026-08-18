output "namespace" { value = var.namespace }
output "cluster_name" { value = var.cluster_name }
output "http_service" { value = "${var.cluster_name}-es-http" }
output "password_secret" { value = "${var.cluster_name}-es-elastic-user" }
output "http_ca_secret" { value = "${var.cluster_name}-es-http-certs-public" }

