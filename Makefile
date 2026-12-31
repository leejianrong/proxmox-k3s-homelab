# Run `make` to list the commands.
.DEFAULT_GOAL := help
# The kubectl that comes with K3s ignores ~/.kube/config without this.
export KUBECONFIG ?= $(HOME)/.kube/config
CONTEXT := k3s-homelab
FOR ?= 8h

.PHONY: help status headlamp headlamp-token headlamp-install verify node-health node-config tunnel-test tunnel-test-down docs docs-build check hooks

help: ## List the commands
	@awk -F':.*## ' '/^[a-z0-9-]+:.*## /{printf "  make %-18s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

status: ## Show the homelab nodes and any pod that is not running
	@kubectl --context $(CONTEXT) get nodes
	@kubectl --context $(CONTEXT) get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded

verify: ## Check nodes, DNS and pod traffic (makes temporary pods)
	@scripts/verify-cluster.sh

node-health: ## Check disk, memory and services on each node
	@scripts/node-health.sh

node-config: ## Save each node's K3s config to git (asks for sudo)
	@scripts/capture-node-config.sh

headlamp: ## Open the Headlamp tunnel
	@scripts/headlamp.sh open

headlamp-token: ## Copy a login token (FOR=24h to change how long it lasts)
	@scripts/headlamp.sh token $(FOR)

headlamp-install: ## Install or update Headlamp on the homelab
	helm upgrade --install headlamp headlamp --repo https://kubernetes-sigs.github.io/headlamp/ \
	  --version 0.47.0 -n headlamp --create-namespace -f cluster/headlamp/values.yaml \
	  --kube-context $(CONTEXT) --wait
	kubectl --context $(CONTEXT) apply -f cluster/headlamp/viewer-rbac.yaml

tunnel-test: ## Publish a throwaway public page for two hours
	@scripts/tunnel-test.sh up

tunnel-test-down: ## Remove the throwaway page
	@scripts/tunnel-test.sh down

docs: ## Preview the docs site on this PC
	@scripts/docs-serve.sh

docs-build: ## Build the docs site and fail on broken links
	uv run --frozen zensical build --strict --clean

check: docs-build ## Run the checks that CI runs
	@scripts/check.sh

hooks: ## Turn on the pre-push checks (once per clone)
	git config core.hooksPath .githooks
