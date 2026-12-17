# Changelog

## 3.2.0

- Added `total` to the order, so a client does not sum the lines itself.
- `PATCH /orders/{id}` takes `If-Match`. Without it, an amendment still succeeds, as in 3.1.

## 3.1.0

- Added `GET /orders?customerId=`.
- `429` responses carry `Retry-After`.
