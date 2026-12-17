# Architecture

## Placing an order

The order and the event that announces it are written in one transaction. The event leaves the database later,
so a crash between the two can never lose an event or publish one for an order that was not saved.

```mermaid
sequenceDiagram
    autonumber
    participant BFF as checkout-bff
    participant API as order-api
    participant DB as orders-db
    participant PUB as order-event-publisher
    participant S as order-events
    BFF->>API: POST /orders (Idempotency-Key)
    API->>DB: BEGIN
    API->>DB: insert order and lines
    API->>DB: insert outbox row OrderPlaced
    API->>DB: COMMIT
    API-->>BFF: 201 Created, order id
    loop every 200 ms
        PUB->>DB: read unpublished outbox rows
        PUB->>S: publish OrderPlaced
        PUB->>DB: mark rows published
    end
```

> [!NOTE]
> The publisher can publish an event twice if it stops between publishing and marking the row. Every consumer
> de-duplicates by the event id, which is the outbox row's id.

## The ledger

```mermaid
erDiagram
    ORDER ||--|{ ORDER_LINE : has
    ORDER ||--o{ ORDER_CHANGE : "is changed by"
    ORDER_CHANGE ||--|| OUTBOX : "is announced by"
    ORDER {
        uuid id PK
        text customer_id
        text status
        timestamptz placed_at
        int version
    }
    ORDER_LINE {
        uuid order_id FK
        int position
        text sku
        int quantity
        numeric unit_price
    }
    ORDER_CHANGE {
        uuid id PK
        uuid order_id FK
        text kind
        jsonb body
    }
    OUTBOX {
        uuid id PK
        text event_type
        jsonb payload
        timestamptz published_at
    }
```

## Why one service writes orders

Two writers would need to agree on the order's version and on which events to raise. One writer keeps the rule in one
place, and every other system reads the stream.

| Option | Considered | Chosen | Reason |
| --- | --- | --- | --- |
| One service writes, others read the stream | Yes | Yes | One place holds every rule; consumers scale on their own |
| Each squad writes its own part of the order | Yes | No | Two writers race on the version; rules split across services |
| A shared library that writes to the database | Yes | No | Every consumer would need database credentials and the same release |
