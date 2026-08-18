resource "elasticstack_elasticsearch_index_template" "lab" {
  name           = "lab-index-template"
  index_patterns = ["lab-*"]
  priority       = 100
  template {
    settings = jsonencode({
      number_of_shards   = "1"
      number_of_replicas = "1"
    })
  }
  metadata = jsonencode({ managed_by = "terraform" })
}

