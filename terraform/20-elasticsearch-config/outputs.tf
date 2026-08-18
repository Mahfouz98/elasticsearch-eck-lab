output "snapshot_repository" { value = elasticstack_elasticsearch_snapshot_repository.lab.name }
output "slm_policy" { value = elasticstack_elasticsearch_snapshot_lifecycle.lab.name }
output "index_template" { value = elasticstack_elasticsearch_index_template.lab.name }

