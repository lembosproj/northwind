# checkout-session-cache

In-flight baskets and funnel state, in Redis built from the cloud's `redis` module. Loss is survivable; latency is not.

| Key | Holds | Written by | Expires after |
| --- | --- | --- | --- |
| `basket:{id}` | A basket's lines | `cart-service` | 30 days |
| `funnel:{session}` | The step a customer is on | `checkout-bff` | 2 hours |
| `idem:{key}` | The answer to a repeated request | `checkout-bff` | 24 hours |

> [!NOTE]
> The cache is not backed up. If it is lost, customers find empty baskets, and orders already placed are untouched.

| Setting | Sandbox | Prod |
| --- | --- | --- |
| Memory | 1 GiB | 13 GiB |
| Eviction | `allkeys-lru` | `volatile-lru` |
| Replicas | 0 | 1 |
