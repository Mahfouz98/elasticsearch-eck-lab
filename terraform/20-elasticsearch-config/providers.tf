provider "elasticstack" {
  elasticsearch {
    endpoints = [var.elasticsearch_endpoint]
    username  = var.elasticsearch_username
    password  = var.elasticsearch_password
    ca_file   = var.elasticsearch_ca_file
  }
}

