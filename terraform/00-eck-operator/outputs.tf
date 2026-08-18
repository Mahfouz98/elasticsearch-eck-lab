output "operator_namespace" { value = kubernetes_namespace_v1.operator.metadata[0].name }
output "managed_namespace" { value = var.managed_namespace }
output "operator_chart_version" { value = helm_release.eck_operator.version }

