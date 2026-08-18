locals {
  values = templatefile("${path.module}/../../helm/eck-elasticsearch-values-lab.yaml", {
    cluster_name          = var.cluster_name
    elasticsearch_version = var.elasticsearch_version
    pvc_size              = var.pvc_size
    s3_endpoint           = trimsuffix(var.s3_endpoint, "/")
    s3_host_ip            = var.s3_host_ip
  })
}

resource "kubernetes_namespace_v1" "elasticsearch" {
  metadata { name = var.namespace }
}

resource "kubernetes_secret_v1" "elastic_http_tls" {
  metadata {
    name      = "elastic-home-lab-tls"
    namespace = kubernetes_namespace_v1.elasticsearch.metadata[0].name
  }

  type = "kubernetes.io/tls"

  data = {
    "tls.crt" = file(var.elastic_tls_cert_path)
    "tls.key" = file(var.elastic_tls_key_path)
    "ca.crt"  = file(var.home_lab_ca_path)
  }
}

resource "kubernetes_secret_v1" "snapshot_settings" {
  metadata {
    name      = "snapshot-settings"
    namespace = kubernetes_namespace_v1.elasticsearch.metadata[0].name
  }
  data = {
    "s3.client.default.access_key" = var.s3_access_key
    "s3.client.default.secret_key" = var.s3_secret_key
  }
  type = "Opaque"
}

resource "kubernetes_secret_v1" "elasticsearch_truststore" {
  metadata {
    name      = "elasticsearch-custom-truststore"
    namespace = kubernetes_namespace_v1.elasticsearch.metadata[0].name
  }

  binary_data = {
    cacerts = filebase64(var.elasticsearch_truststore_path)
  }
}

resource "helm_release" "elasticsearch" {
  name       = var.cluster_name
  namespace  = kubernetes_namespace_v1.elasticsearch.metadata[0].name
  repository = "https://helm.elastic.co"
  chart      = "eck-elasticsearch"
  version    = var.eck_elasticsearch_chart_version
  wait       = true
  timeout    = 3600
  values     = [local.values]
  depends_on = [kubernetes_secret_v1.snapshot_settings]
}

resource "kubernetes_manifest" "elasticsearch_servers_transport" {
  manifest = {
    apiVersion = "traefik.io/v1alpha1"
    kind       = "ServersTransport"

    metadata = {
      name      = "es-backend-tls"
      namespace = kubernetes_namespace_v1.elasticsearch.metadata[0].name
    }

    spec = {
      serverName = "elastic.home.lab"

      rootCAs = [
        {
          secret = "elastic-home-lab-tls"
        }
      ]
    }
  }

  depends_on = [
    kubernetes_secret_v1.elastic_http_tls
  ]
}