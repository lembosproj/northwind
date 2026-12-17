# Ordering

The order lifecycle: placement, amendment, cancellation and hand-off to fulfilment. Every order at Northwind is created
and changed by one service, [`ordering/order-api`](../../components/order-api/README.md), and every change is
published on [`ordering/order-events`](../../apis/order-events/README.md).

## The life of an order

```mermaid
stateDiagram-v2
    [*] --> Placed: PlaceOrder
    Placed --> Amended: AmendOrder
    Amended --> Amended: AmendOrder
    Placed --> Cancelled: CancelOrder
    Amended --> Cancelled: CancelOrder
    Placed --> HandedOff: payment captured
    Amended --> HandedOff: payment captured
    HandedOff --> [*]
    Cancelled --> [*]
```

| State | Who moves it there | Event published | Can be amended | Can be cancelled | Refund owed |
| --- | --- | --- | --- | --- | --- |
| Placed | The customer, through checkout | `OrderPlaced` | Yes | Yes | No |
| Amended | The customer or customer support | `OrderAmended` | Yes | Yes | No |
| Cancelled | The customer, support, or a failed payment | `OrderCancelled` | No | No | Only if captured |
| Handed off | Ordering, once payment is captured | `OrderHandedOff` | No | No | Through fulfilment |

> [!TIP]
> A service that needs to know when an order changes reads the event stream. Calling the Orders API in a loop to
> find out is refused by its rate limit at peak.

## Pages

- [Glossary](glossary.md): the words Ordering uses, and what each one does not mean.
