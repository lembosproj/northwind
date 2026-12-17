# cart-service

Holds baskets between visits, so a customer who comes back finds what they left. Baskets live in
[`checkout-session-cache`](../../resources/checkout-session-cache/README.md) for 30 days.

| Operation | Method and path | Writes | Typical latency |
| --- | --- | --- | ---: |
| Read a basket | `GET /baskets/{id}` | No | 3 ms |
| Add or change a line | `PUT /baskets/{id}/lines/{sku}` | Yes | 5 ms |
| Remove a line | `DELETE /baskets/{id}/lines/{sku}` | Yes | 5 ms |
| Price a basket | `POST /baskets/{id}/price` | No | 40 ms, it asks the Orders API |

> [!TIP]
> Prices shown in the basket are indicative. The order service fixes the price when the order is placed.
