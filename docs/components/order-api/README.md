# order-api

The order service. Everything that creates or changes an order goes through it. It serves the
[Orders API](../../apis/orders-api/README.md) and writes the order ledger in
[`orders-db`](../../resources/orders-db/README.md).

## Configuration

Every setting is an environment variable. The component's spec in Lembos sets the ones marked **Spec**; the others
come from the platform when the component is placed.

| Variable | Required | Default | Set by | Example | What it does | Since |
| --- | --- | --- | --- | --- | --- | --- |
| `ORDERS_DB_HOST` | Yes | | Platform | `orders-db.ordering.svc` | The ledger's host, from the `orders-db` resource's outputs | 1.0 |
| `ORDERS_DB_NAME` | Yes | | Platform | `orders` | The ledger's database | 1.0 |
| `ORDERS_DB_POOL_SIZE` | No | `20` | Spec | `40` | Connections each replica keeps open | 1.2 |
| `ORDERS_IDEMPOTENCY_WINDOW` | No | `24h` | Spec | `48h` | How long a repeated `Idempotency-Key` returns the first answer | 2.0 |
| `ORDERS_MAX_LINES` | No | `200` | Spec | `500` | The most lines one order may have; more is refused with `422` | 2.1 |
| `ORDERS_RATE_LIMIT_PER_CLIENT` | No | `50` | Spec | `100` | Requests per second one client may make | 2.3 |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | No | | Platform | `http://otel-collector:4317` | Where traces and metrics go | 1.0 |

> [!IMPORTANT]
> `ORDERS_DB_POOL_SIZE` times the number of replicas must stay under the database's connection limit, which is 400 in
> `prod`. Six replicas at 40 is 240; check before raising either.

## Health

| Endpoint | Answers | Used by |
| --- | --- | --- |
| `/health/live` | `200` while the process runs | Kubernetes liveness |
| `/health/ready` | `200` once the ledger answers | Kubernetes readiness, the release gate |
| `/dependencies` | What it reaches and whether each answers | Lembos, on the component's page |

## Pages

- [Operations](operations.md)
