resource "elasticstack_elasticsearch_snapshot_repository" "lab" {
  name   = var.repository_name
  verify = true
  s3 {
    bucket            = var.s3_bucket
    base_path         = var.s3_base_path
    client            = "default"
    endpoint          = var.s3_endpoint
    path_style_access = true
    compress          = true
  }
}

