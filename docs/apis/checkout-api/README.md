# Checkout API

The backend-for-frontend the checkout funnel calls. It is for the funnel only; another service that needs orders uses
the [Orders API](../orders-api/README.md).

> [!CAUTION]
> This API is in beta and changes with the front end. A call from outside the funnel is refused at the gateway.

| Method | Path | Step of the funnel |
| --- | --- | --- |
| `GET` | `/basket` | Basket |
| `PUT` | `/basket/address` | Address |
| `GET` | `/basket/delivery-options` | Delivery option |
| `POST` | `/basket/pay` | Payment |
| `GET` | `/orders/{id}/status` | Confirmation |
