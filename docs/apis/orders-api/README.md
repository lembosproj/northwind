# Orders API

Place, amend and cancel orders. The most-consumed interface at Northwind. The contract is
[`apps/specs/ordering/orders-api`](../../../apps/specs/ordering/orders-api), and Lembos shows each version on the
API's page.

## Versions

| Version | Status | Published | Consumers | Breaking against the one before | Supported until |
| --- | --- | --- | --- | --- | --- |
| 3.2.0 | Current | 2026-10-02 | `checkout/checkout-bff` | No | |
| 3.1.0 | Deprecated | 2026-06-15 | `checkout/cart-service` | No | 2027-03-31 |

> [!WARNING]
> 3.1.0 is retired on 31 March 2027. `checkout/cart-service` still calls it; the Checkout Squad has the move to 3.2 in
> its plan.

## Operations

| Method | Path | Does | Idempotent | Rate limited | Errors it may return |
| --- | --- | --- | --- | --- | --- |
| `POST` | `/orders` | Places an order | With `Idempotency-Key` | Yes | `400`, `409`, `422`, `429` |
| `GET` | `/orders/{id}` | Reads an order | Yes | Yes | `404` |
| `PATCH` | `/orders/{id}` | Amends lines or the address | With `If-Match` | Yes | `404`, `409`, `412`, `422` |
| `POST` | `/orders/{id}/cancel` | Cancels an order | Yes | Yes | `404`, `409` |
| `GET` | `/orders?customerId=` | Lists a customer's orders, newest first | Yes | Yes | `400` |

## An example

```http
POST /orders HTTP/1.1
Host: orders.northwind.internal
Content-Type: application/json
Idempotency-Key: 3b0f6f0e-9b2e-4d7b-8f0e-1b6d9a7c2e11

{
  "customerId": "c-20931",
  "lines": [
    { "sku": "MUG-BLUE-350", "quantity": 2 },
    { "sku": "TEA-EARLGREY-100", "quantity": 1 }
  ]
}
```

```json
{
  "id": "7d5b9a0e-4f43-4c4e-9a50-2e8c3a1d6f21",
  "status": "Placed",
  "version": 1,
  "total": { "amount": "23.40", "currency": "EUR" }
}
```

## Errors

| Status | Code | Means | What the client should do |
| --- | --- | --- | --- |
| `409` | `order-not-amendable` | The order was handed off or cancelled | Show the order's state; do not retry |
| `412` | `version-mismatch` | `If-Match` named an older version | Read the order again, then amend |
| `422` | `too-many-lines` | More lines than `ORDERS_MAX_LINES` | Split the basket |
| `429` | `rate-limited` | Too many requests from this client | Wait for `Retry-After` |

## Pages

- [Changelog](changelog.md)
