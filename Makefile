.PHONY: sync infra dev infra-down routes

SHELL := /bin/bash
SCRIPTS := scripts

ifeq ($(OS),Windows_NT)
  RUN_SYNC := powershell -ExecutionPolicy Bypass -File $(SCRIPTS)/sync.ps1
  RUN_DEV := powershell -ExecutionPolicy Bypass -File $(SCRIPTS)/dev.ps1
  RUN_ROUTES := powershell -ExecutionPolicy Bypass -File $(SCRIPTS)/init-apisix-routes.ps1
else
  RUN_SYNC := bash $(SCRIPTS)/sync.sh
  RUN_DEV := bash $(SCRIPTS)/dev.sh
  RUN_ROUTES := bash $(SCRIPTS)/init-apisix-routes.sh
endif

sync:
	$(RUN_SYNC)

infra:
	docker compose -f deploy/docker-compose.yml --profile infra up -d --build
	$(RUN_ROUTES)

dev:
	$(RUN_DEV)

routes:
	$(RUN_ROUTES)

infra-down:
	docker compose -f deploy/docker-compose.yml --profile infra down
