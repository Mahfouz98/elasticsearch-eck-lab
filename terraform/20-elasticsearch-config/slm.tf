resource "elasticstack_elasticsearch_snapshot_lifecycle" "lab" {
  name                 = "lab-snapshot-policy"
  repository           = elasticstack_elasticsearch_snapshot_repository.lab.name
  schedule             = var.slm_schedule
  snapshot_name        = "<lab-snapshot-{now{yyyy.MM.dd-HH.mm.ss}}>"
  indices              = ["*"]
  ignore_unavailable   = true
  include_global_state = true
  partial              = false
  expire_after         = var.slm_expire_after
  min_count            = var.slm_min_count
  max_count            = var.slm_max_count
  metadata = jsonencode({
    managed_by  = "terraform"
    environment = "lab"
  })
}
