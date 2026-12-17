# Order events

The order lifecycle as a stream. Anything that reacts to orders reads this rather than polling the Orders API. The
contract is [`apps/specs/ordering/order-events`](../../../apps/specs/ordering/order-events).

| Event | Raised when | Key | Carries | Ordered within | Retained |
| --- | --- | --- | --- | --- | --- |
| `OrderPlaced` | An order is placed | Order id | The lines, prices and total | The order | 7 days |
| `OrderAmended` | Lines or the address change | Order id | What changed, and the new version | The order | 7 days |
| `OrderCancelled` | An order is cancelled | Order id | The reason | The order | 7 days |
| `OrderHandedOff` | Fulfilment takes the order | Order id | The fulfilment reference | The order | 7 days |

> [!IMPORTANT]
> Events about one order arrive in order. Events about different orders do not; never assume one order's event came
> before another's.

```json
{
  "id": "0f9e7c1a-5a1b-4e9b-9d0a-6c6b2f3a8e44",
  "type": "OrderAmended",
  "occurredAt": "2026-12-17T09:41:08Z",
  "orderId": "7d5b9a0e-4f43-4c4e-9a50-2e8c3a1d6f21",
  "version": 2,
  "changes": { "address": { "postcode": "1012 AB" } }
}
```

## Consuming the stream

```mermaid
sequenceDiagram
    participant S as order-events
    participant C as A consumer
    participant D as Its store
    S->>C: event
    C->>D: was this event id seen?
    alt seen before
        C-->>S: acknowledge, do nothing
    else new
        C->>D: apply the change and record the id
        C-->>S: acknowledge
    end
```
