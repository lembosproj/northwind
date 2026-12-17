# Northwind documentation

The documentation each Northwind team keeps beside its code. Every folder here belongs to one thing in the Lembos
catalog, and Lembos shows it in that thing's **Docs** tab, read at the commit it was taken from.

| Folder | Catalog entity | Type | Owner |
| --- | --- | --- | --- |
| [`commerce/`](commerce/README.md) | `northwind/commerce` | Business area | Commerce Tribe |
| [`commerce/ordering/`](commerce/ordering/README.md) | `commerce/ordering` | Capability | Ordering Squad |
| [`commerce/checkout/`](commerce/checkout/README.md) | `commerce/checkout` | Capability | Checkout Squad |
| [`systems/order-management/`](systems/order-management/README.md) | `ordering/order-management` | Software system | Ordering Squad |
| [`systems/checkout-experience/`](systems/checkout-experience/README.md) | `checkout/checkout-experience` | Software system | Checkout Squad |
| [`components/order-api/`](components/order-api/README.md) | `ordering/order-api` | Component | Ordering Squad |
| [`components/order-event-publisher/`](components/order-event-publisher/README.md) | `ordering/order-event-publisher` | Component | Ordering Squad |
| [`components/checkout-bff/`](components/checkout-bff/README.md) | `checkout/checkout-bff` | Component | Checkout Squad |
| [`components/cart-service/`](components/cart-service/README.md) | `checkout/cart-service` | Component | Checkout Squad |
| [`components/order-flow-monitor/`](components/order-flow-monitor/README.md) | `platform/order-flow-monitor` | Component | Runtime Squad |
| [`apis/orders-api/`](apis/orders-api/README.md) | `ordering/orders-api` | API, OpenAPI | Ordering Squad |
| [`apis/order-events/`](apis/order-events/README.md) | `ordering/order-events` | API, AsyncAPI | Ordering Squad |
| [`apis/checkout-api/`](apis/checkout-api/README.md) | `checkout/checkout-api` | API, OpenAPI | Checkout Squad |
| [`resources/orders-db/`](resources/orders-db/README.md) | `ordering/orders-db` | Resource, Postgres | Ordering Squad |
| [`resources/checkout-session-cache/`](resources/checkout-session-cache/README.md) | `checkout/checkout-session-cache` | Resource, Redis | Checkout Squad |

> [!NOTE]
> A page here is read by Lembos when a team asks for it, or when the folder's source changes. Merge the change, then
> press **Read again** on the entity's Docs tab.

## Writing a page

- One folder per entity. Its `README.md` is the first page; other pages sit beside it.
- Diagrams are [Mermaid](https://mermaid.js.org) in a `mermaid` fence. They are drawn where the page is read.
- GitHub alerts (`> [!NOTE]`, `> [!WARNING]` and the rest) are shown as alerts.
- Raw HTML is shown as text, so a page cannot run code in a reader's browser.
