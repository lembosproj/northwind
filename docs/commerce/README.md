# Commerce

Choosing, pricing and buying: everything a customer does before fulfilment starts. Commerce is a business area with
two capabilities, each owned by one squad of the Commerce Tribe.

```mermaid
flowchart LR
    customer([Customer]) --> checkout
    subgraph commerce[Commerce]
        checkout[Checkout<br/>basket to payment]
        ordering[Ordering<br/>the order lifecycle]
    end
    checkout -- places orders --> ordering
    ordering -- order events --> fulfilment([Fulfilment])
    ordering -- order events --> observability([Platform observability])
```

## Capabilities

| Capability | Owns | Squad | Systems | Customer facing | Tier |
| --- | --- | --- | --- | --- | --- |
| [Ordering](ordering/README.md) | Placement, amendment, cancellation and hand-off of an order | Ordering Squad | `ordering/order-management` | No | 1 |
| [Checkout](checkout/README.md) | The funnel from basket to payment | Checkout Squad | `checkout/checkout-experience` | Yes | 1 |

## How the tribe works

- Each squad releases its own systems. A release crosses environments in the order `sandbox`, then `prod`.
- A change to a published API is reviewed by every squad that consumes it. Lembos lists them on the API's page.
- Incidents are owned by the squad that owns the failing component, not by whoever notices them first.

> [!IMPORTANT]
> Ordering and Checkout are both tier 1. A change that can stop a customer from paying needs a second reviewer from
> the other squad.

## Quarter plan

```mermaid
gantt
    title Commerce, this quarter
    dateFormat YYYY-MM-DD
    section Ordering
    Orders API 3.2 adoption   :active, o1, 2027-01-04, 6w
    Outbox lag alerting       :o2, after o1, 3w
    section Checkout
    Basket recovery           :c1, 2027-01-11, 5w
    Checkout API 2.0 design   :c2, after c1, 4w
```
