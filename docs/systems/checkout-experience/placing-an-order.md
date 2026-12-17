# Placing an order from checkout

```mermaid
sequenceDiagram
    actor C as Customer
    participant B as checkout-bff
    participant K as checkout-session-cache
    participant O as order-api
    participant E as order-events
    C->>B: Pay
    B->>K: read the basket
    B->>O: POST /orders with the basket's lines
    O-->>B: 201 Created
    B->>K: clear the basket
    B-->>C: Confirmation page
    E-->>B: OrderHandedOff
    B-->>C: Status changes to Preparing
```

The idempotency key is the basket's id. A customer who presses **Pay** twice places one order.

```typescript
const response = await fetch(`${ordersApi}/orders`, {
  method: "POST",
  headers: {
    "Content-Type": "application/json",
    "Idempotency-Key": basket.id,
  },
  body: JSON.stringify({ customerId: basket.customerId, lines: basket.lines }),
});
```
