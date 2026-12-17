# Checkout

The funnel from basket to payment, and the front end a customer actually sees. Checkout owns
[`checkout/checkout-experience`](../../systems/checkout-experience/README.md).

## The funnel

```mermaid
flowchart TD
    browse[Browse] --> basket[Basket]
    basket --> address[Address]
    address --> delivery[Delivery option]
    delivery --> payment[Payment]
    payment -->|authorised| placed([Order placed])
    payment -->|declined| payment
    basket -.->|left for later| saved[(Saved basket)]
    saved -.-> basket
```

## How the funnel is doing

Measured weekly, from the first visit to the basket page. The targets are this quarter's.

| Step | Visitors | Continue | Drop-off | Target drop-off | Median time on step | 95th percentile | Main reason to leave |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Basket | 182,400 | 121,300 | 33.5% | 30% | 41 s | 3 min 10 s | Delivery cost shown too late |
| Address | 121,300 | 109,900 | 9.4% | 8% | 58 s | 2 min 45 s | Postcode lookup slow |
| Delivery option | 109,900 | 104,100 | 5.3% | 5% | 12 s | 40 s | No next-day option |
| Payment | 104,100 | 96,200 | 7.6% | 6% | 1 min 20 s | 4 min 05 s | Card declined |
| Placed | 96,200 | | | | | | |

> [!WARNING]
> The basket step is above target for the third week. The basket recovery work in this quarter's plan addresses it;
> until then, do not add steps to the funnel.
