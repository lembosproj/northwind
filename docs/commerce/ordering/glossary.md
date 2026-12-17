# Ordering glossary

Words with one meaning each, used the same way in code, events and these pages.

| Term | Means | Does not mean |
| --- | --- | --- |
| Order | A customer's request to buy lines at agreed prices | A basket; a basket becomes an order only when placed |
| Line | One product, a quantity and the unit price agreed at placement | A price looked up again later |
| Amendment | A change to an order's lines or address before hand-off | A new order |
| Hand-off | The moment fulfilment takes the order | Delivery |
| Ledger | The `orders-db` table set that records every change | A report or a read model |
| Outbox | Rows written with a change, published after it commits | A queue the service reads from |

> [!NOTE]
> Prices are fixed when an order is placed. An amendment that adds a line prices the new line at the time of the
> amendment; it never reprices lines already on the order.
