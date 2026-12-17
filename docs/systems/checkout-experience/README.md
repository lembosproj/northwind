# Checkout experience

The basket, the funnel, and the front end a customer actually sees. It places orders through the order service and
follows them on the order stream, so the confirmation page updates as the order moves.

```mermaid
flowchart LR
    browser([Browser]) --> bff[checkout-bff]
    bff --> cart[cart-service]
    bff --> cache[(checkout-session-cache)]
    cart --> cache
    bff -->|Orders API| orderapi[order-api]
    events{{order-events}} --> bff
```

| Component | What it holds | Survives a restart | Scales on | Max replicas | Cold start |
| --- | --- | --- | --- | ---: | ---: |
| [`checkout/checkout-bff`](../../components/checkout-bff/README.md) | Nothing; every request is complete | Yes | Requests per second | 20 | 3 s |
| [`checkout/cart-service`](../../components/cart-service/README.md) | Saved baskets, in the session cache | Yes | Basket writes per second | 8 | 4 s |

> [!TIP]
> Losing the session cache loses baskets in progress, not orders. A customer sees an empty basket and can start again;
> nothing they paid for is lost.

## Pages

- [Placing an order from checkout](placing-an-order.md)
