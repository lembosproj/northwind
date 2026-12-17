# checkout-bff

The funnel's backend-for-frontend. It serves the [Checkout API](../../apis/checkout-api/README.md), places orders
through the order service, and follows them on the order stream.

| Calls | Through | For | Timeout | Retries | When it fails |
| --- | --- | --- | ---: | ---: | --- |
| `ordering/order-api` | Orders API 3.2 | Placing an order | 2 s | 2, same idempotency key | The customer sees "Try again"; nothing is charged |
| `checkout/cart-service` | HTTP | Reading and saving baskets | 500 ms | 1 | The basket is read from the session cache directly |
| `checkout/checkout-session-cache` | Redis | The funnel's state | 50 ms | 0 | The funnel starts again from the basket |

> [!NOTE]
> The BFF is only for the checkout front end. Another service that needs orders uses the Orders API or the stream.

```json
{
  "dependencies": [
    { "name": "ordering/order-api", "reachable": true, "latencyMs": 18 },
    { "name": "checkout/cart-service", "reachable": true, "latencyMs": 4 },
    { "name": "checkout/checkout-session-cache", "reachable": true, "latencyMs": 1 }
  ]
}
```
