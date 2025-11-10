# PostgreSQL Monitoring with Postgres Exporter, Prometheus, and Grafana

![banner](./banner.png)

This repository demonstrates how to monitor a **PostgreSQL** database in real time using  
[`postgres_exporter`](https://github.com/prometheus-community/postgres_exporter),  
**Prometheus**, and **Grafana** — with `pgbench` providing a simple workload generator.

The goal is to help you understand what metrics the Postgres Exporter exposes,  
how to collect them with Prometheus, and how to visualize them in Grafana.

---

## overview

| Component | Purpose |
|------------|----------|
| **PostgreSQL 17** | Database under observation |
| **Postgres Exporter** | Exposes internal PostgreSQL metrics as Prometheus data |
| **Prometheus** | Scrapes metrics from the exporter every few seconds |
| **Grafana** | Visualizes metrics using prebuilt dashboards |
| **pgbench** | Generates database activity to make the graphs move |

All components are containerized and orchestrated via **Docker Compose**,  
with helper commands provided through a **Makefile**.

---

## getting started

### 1. Clone this repository

```bash
git clone https://github.com/tiagomelo/go-psql-grafana-example.git
cd go-psql-grafana-example
```

### 2. Configure environment variables

Edit `.env` if you wish to change credentials or ports.

Default values:

```env
POSTGRES_USER=postgres
POSTGRES_PASSWORD=x63Qd7qb
POSTGRES_DB=example
POSTGRES_HOST=localhost
POSTGRES_PORT=5432
```

---

## stack setup

### start PostgreSQL and monitoring stack

```bash
make start-monitoring
```

This starts:

* PostgreSQL
* Postgres Exporter
* Prometheus
* Grafana

---

### Initialize and run pgbench (to generate activity)

```bash
make run-benchmark
```

This will:

1. Initialize the `pgbench` schema (if not yet initialized)
2. Launch continuous load generation
3. Keep running until you stop it with **Ctrl-C**

---

### Reset benchmark data

```bash
make reset-benchmark
```

Drops and recreates the `public` schema, then reinitializes `pgbench`.

---

### Stop and clean up

```bash
make clean
```

Removes all containers and volumes.

---

## access Grafana

* **URL:** [http://localhost:3000](http://localhost:3000)
* **User:** `admin`
* **Password:** `admin123`

Once Grafana is up, you’ll find two dashboards automatically provisioned:

| Dashboard                                                                               | Grafana ID | Description                             |
| --------------------------------------------------------------------------------------- | ---------- | --------------------------------------- |
| [Postgres Overview](https://grafana.com/grafana/dashboards/14114-postgres-overview/)    | 14114      | TPS, cache hit ratio, checkpoints, etc. |
| [PostgreSQL Database](https://grafana.com/grafana/dashboards/9628-postgresql-database/) | 9628       | Sessions, locks, WAL, and more          |

Each dashboard has been updated to:

```json
"refresh": "5s",
"time": { "from": "now-5m", "to": "now" },
"datasource": "Prometheus"
```

so they update in real time.

---

## how Postgres Exporter works

The [Postgres Exporter](https://github.com/prometheus-community/postgres_exporter) connects to PostgreSQL
and runs SQL queries against internal views such as:

* `pg_stat_database`
* `pg_stat_bgwriter`
* `pg_stat_activity`
* `pg_statio_user_tables`

It exposes the results at [http://localhost:9187/metrics](http://localhost:9187/metrics) in Prometheus format, e.g.:

```
pg_stat_database_xact_commit{datname="example"} 13245
pg_stat_bgwriter_buffers_backend_fsync 4
pg_up 1
```

Prometheus scrapes these metrics periodically, and Grafana visualizes them.

---

## Prometheus configuration

[`prometheus.yml`](./prometheus.yml):

```yaml
scrape_configs:
  - job_name: 'postgres'
    scrape_interval: 10s
    static_configs:
      - targets: ['postgres_exporter:9187']
```

---

## useful [Makefile](./Makefile) targets

| Target                  | Description                                                |
| ----------------------- | ---------------------------------------------------------- |
| `make start-psql`       | Start PostgreSQL                                           |
| `make start-monitoring` | Start full stack (Postgres, Exporter, Prometheus, Grafana) |
| `make init-benchmark`   | Initialize pgbench schema                                  |
| `make reset-benchmark`  | Drop & reinitialize schema                                 |
| `make run-benchmark`    | Run continuous load for Grafana visualization              |
| `make clean`            | Remove all containers and volumes                          |

---

## cleanup

```bash
make clean
```

---

## references

* [Postgres Exporter GitHub](https://github.com/prometheus-community/postgres_exporter)
* [Grafana Dashboards for PostgreSQL](https://grafana.com/grafana/dashboards/?search=postgres)
* [Prometheus Documentation](https://prometheus.io/docs/introduction/overview/)
* [pgbench Manual](https://www.postgresql.org/docs/current/pgbench.html)

