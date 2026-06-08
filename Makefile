.PHONY: sync infra dev infra-down

sync:
	powershell -ExecutionPolicy Bypass -File scripts/sync.ps1

infra:
	docker compose -f deploy/docker-compose.yml --profile infra up -d --build
	powershell -ExecutionPolicy Bypass -File scripts/init-apisix-routes.ps1

dev:
	powershell -ExecutionPolicy Bypass -File scripts/dev.ps1

infra-down:
	docker compose -f deploy/docker-compose.yml --profile infra down
