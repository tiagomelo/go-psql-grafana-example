.DEFAULT_GOAL := help

include .env
export

# benchmark variables
SCALE_FACTOR ?= 50
NUMBER_OF_CLIENTS ?= 10
NUMBER_OF_THREADS ?= 3

# PSQL domain source name string
PSQL_DSN ?= $(POSTGRES_USER):$(POSTGRES_PASSWORD)@$(POSTGRES_HOST):$(POSTGRES_PORT)/$(POSTGRES_DB)

.PHONY: help
## help: shows this help message
help:
	@ echo "Usage: make [target]\n"
	@ sed -n 's/^##//p' ${MAKEFILE_LIST} | column -t -s ':' |  sed -e 's/^/ /'

# ==============================================================================
# DB

.PHONY: dsn
## dsn: shows the psql dsn string
dsn:
	@ echo $(PSQL_DSN)

.PHONY: start-psql
## start-psql: starts psql instance
start-psql:
	@ docker-compose up -d $(POSTGRES_DATABASE_CONTAINER_NAME)
	@ echo "Waiting for Postgres to start..."
	@ until docker exec $(POSTGRES_DATABASE_CONTAINER_NAME) psql -U $(POSTGRES_USER) -d $(POSTGRES_DB)  -c "SELECT 1;" >/dev/null 2>&1; do \
		echo "Postgres not ready, sleeping for 5 seconds..."; \
		sleep 5; \
	done
	@ echo "Postgres is up and running."

.PHONY: stop-psql
## stop-psql: stops psql instance
stop-psql:
	@ docker-compose down $(POSTGRES_DATABASE_CONTAINER_NAME)

.PHONY: psql-console
## psql-console: opens psql terminal
psql-console: export PGPASSWORD=$(POSTGRES_PASSWORD)
psql-console: start-psql
	@ docker exec -it $(POSTGRES_DATABASE_CONTAINER_NAME) psql -U $(POSTGRES_USER) -d $(POSTGRES_DB)

# ==============================================================================
# Monitoring

.PHONY: start-monitoring
## start-monitoring: starts monitoring stack (Prometheus, Grafana, Postgres Exporter)
start-monitoring: start-psql
	@ docker-compose up -d $(PROMETHEUS_CONTAINER_NAME) $(GRAFANA_CONTAINER_NAME) $(POSTGRES_EXPORTER_CONTAINER_NAME) $(GRAFANA_RENDERER_CONTAINER_NAME)

.PHONY: stop-monitoring
## stop-monitoring: stops monitoring stack (Prometheus, Grafana, Postgres Exporter)
stop-monitoring:
	@ docker-compose down $(PROMETHEUS_CONTAINER_NAME) $(GRAFANA_CONTAINER_NAME) $(POSTGRES_EXPORTER_CONTAINER_NAME) $(GRAFANA_RENDERER_CONTAINER_NAME)

# ==============================================================================
# Cleaning

.PHONY: clean
## clean: removes all containers and volumes
clean:
	@ docker-compose down -v

# ==============================================================================
# benchmark

.PHONY: init-benchmark
## init-benchmark: initializes pgbench benchmark
init-benchmark: export PGPASSWORD=$(POSTGRES_PASSWORD)
init-benchmark: start-psql
	@ pgbench -h $(POSTGRES_HOST) -p $(POSTGRES_PORT) -U $(POSTGRES_USER) -i -s $(SCALE_FACTOR) $(POSTGRES_DB)

.PHONY: reset-benchmark
## reset-benchmark: drops and re-initializes pgbench schema
reset-benchmark: export PGPASSWORD=$(POSTGRES_PASSWORD)
reset-benchmark: start-psql
	@ echo "Resetting pgbench schema..."
	@ docker exec $(POSTGRES_DATABASE_CONTAINER_NAME) psql -U $(POSTGRES_USER) -d $(POSTGRES_DB) -c "DROP SCHEMA public CASCADE; CREATE SCHEMA public;"
	@ $(MAKE) init-benchmark

.PHONY: run-benchmark
## run-benchmark: runs pgbench benchmark
run-benchmark: export PGPASSWORD=$(POSTGRES_PASSWORD)
run-benchmark: start-psql start-monitoring reset-benchmark
	@ echo "Running pgbench with continuous load (Ctrl-C to stop)..."
	@ pgbench -h $(POSTGRES_HOST) -p $(POSTGRES_PORT) -U $(POSTGRES_USER) \
	  -c $(NUMBER_OF_CLIENTS) -j $(NUMBER_OF_THREADS) -T 999999999 $(POSTGRES_DB)