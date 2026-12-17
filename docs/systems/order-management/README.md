# Order management

The order record and everything that changes it. Order management is tier 1 and revenue-critical: if it stops,
Northwind stops taking money.

```mermaid
flowchart LR
    bff[checkout-bff] -->|HTTPS, Orders API 3.2| api[order-api]
    cart[cart-service] -->|HTTPS, Orders API 3.1| api
    api -->|SQL| db[(orders-db)]
    publisher[order-event-publisher] -->|reads the outbox| db
    publisher -->|Order events 2.0| stream{{order-events}}
    stream --> bff
    stream --> monitor[order-flow-monitor]
```

| Component | Type | Language | Replicas in prod | CPU request | Memory limit | Reads | Writes |
| --- | --- | --- | ---: | ---: | ---: | --- | --- |
| [`ordering/order-api`](../../components/order-api/README.md) | Service | Java | 6 | 500m | 1 GiB | `orders-db` | `orders-db` |
| [`ordering/order-event-publisher`](../../components/order-event-publisher/README.md) | Worker | Java | 2 | 250m | 512 MiB | `orders-db` outbox | `order-events` |

## Service levels

| Objective | Target | Measured over | Error budget | Alert at | Page at |
| --- | --- | --- | --- | --- | --- |
| Orders API availability | 99.95% | 28 days | 20 min | 25% spent in 1 h | 50% spent in 1 h |
| Place order latency, 99th percentile | 400 ms | 28 days | 1% of requests | 600 ms for 10 min | 1 s for 5 min |
| Event lag, outbox to stream | 5 s | 28 days | 0.5% of events | 30 s for 5 min | 2 min for 2 min |

## Pages

- [Architecture](architecture.md): how an order is placed, and why events go through an outbox.
- [Runbook](runbook.md): what to do when an alert fires.
