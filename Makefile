SHELL := /usr/bin/env bash
.PHONY: preflight operator-init operator-plan operator-apply elasticsearch-init elasticsearch-plan elasticsearch-apply es-port-forward config-init config-plan config-apply test-backup status
preflight:
	./scripts/preflight.sh
operator-init:
	terraform -chdir=terraform/00-eck-operator init
operator-plan:
	terraform -chdir=terraform/00-eck-operator plan
operator-apply:
	terraform -chdir=terraform/00-eck-operator apply
elasticsearch-init:
	terraform -chdir=terraform/10-elasticsearch init
elasticsearch-plan:
	terraform -chdir=terraform/10-elasticsearch plan
elasticsearch-apply:
	terraform -chdir=terraform/10-elasticsearch apply
es-port-forward:
	./scripts/port-forward-elasticsearch.sh
config-init:
	terraform -chdir=terraform/20-elasticsearch-config init
config-plan:
	terraform -chdir=terraform/20-elasticsearch-config plan
config-apply:
	terraform -chdir=terraform/20-elasticsearch-config apply
test-backup:
	./scripts/test-snapshot-restore.sh
status:
	kubectl --kubeconfig "$${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}" -n elasticsearch get elasticsearch,pods,pvc,services

