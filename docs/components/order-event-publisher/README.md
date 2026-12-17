# order-event-publisher

Publishes the order lifecycle from the transactional outbox in [`orders-db`](../../resources/orders-db/README.md) to
the [order event stream](../../apis/order-events/README.md). It changes nothing about an order.

```mermaid
flowchart TD
    poll[Poll the outbox every 200 ms] --> any{Rows waiting?}
    any -- no --> poll
    any -- yes --> lock[Lock up to 500 rows, oldest first]
    lock --> publish[Publish each, in order, per order id]
    publish --> ok{Stream accepted?}
    ok -- yes --> mark[Mark rows published]
    ok -- no --> backoff[Wait, doubling up to 30 s]
    backoff --> publish
    mark --> poll
```

| Setting | Default | Range | What it changes |
| --- | --- | --- | --- |
| `OUTBOX_POLL_INTERVAL` | `200ms` | 50 ms to 5 s | How soon a new event leaves |
| `OUTBOX_BATCH_SIZE` | `500` | 1 to 5,000 | Rows locked in one pass |
| `OUTBOX_MAX_BACKOFF` | `30s` | 1 s to 5 min | The longest wait when the stream refuses writes |

> [!WARNING]
> Two publishers would publish events out of order. The deployment runs two replicas, and only the one holding the
> lease publishes; the other waits to take over.

## Pages

- [Runbook](runbook.md)
