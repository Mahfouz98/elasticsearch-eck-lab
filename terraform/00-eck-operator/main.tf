resource "kubernetes_namespace_v1" "operator" {
  metadata { name = var.operator_namespace }
}

resource "helm_release" "eck_operator" {
  name             = "elastic-operator"
  namespace        = kubernetes_namespace_v1.operator.metadata[0].name
  repository       = "https://helm.elastic.co"
  chart            = "eck-operator"
  version          = var.eck_operator_chart_version
  create_namespace = false
  wait             = true
  atomic           = true
  cleanup_on_fail  = true
  timeout          = 600
  values = [yamlencode({
    replicaCount      = 1
    installCRDs       = true
    managedNamespaces = [var.managed_namespace]
  })]
}

