# orders-db

The order ledger, a Postgres database built from the cloud's `postgres` module. Point-in-time recovery is mandatory
here: it is the only record of what customers bought.

| Setting | Sandbox | Prod | Why prod differs |
| --- | --- | --- | --- |
| Instance size | 2 vCPU, 8 GiB | 8 vCPU, 32 GiB | Peak load at month end |
| Storage | 50 GiB | 500 GiB, grows to 2 TiB | Seven years of orders are kept |
| High availability | No | Yes, a standby in a second zone | A zone loss must not stop orders |
| Point-in-time recovery | 1 day | 35 days | Disputes are raised up to a month later |
| Connection limit | 100 | 400 | Six order-api replicas with 40 connections each |
| Deletion protection | No | Yes | A deleted ledger cannot be rebuilt |

> [!CAUTION]
> The resource's spec sets `retention: retain` in prod. Removing the resource from the spec leaves the database in
> place; deleting it is a separate, reviewed change.

## Restoring to a point in time

A restore makes a new database next to the old one; nothing is overwritten.

```bash
lembos resource restore ordering/orders-db \
  --environment northwind/prod \
  --to "2026-12-17T09:30:00Z" \
  --as orders-db-restored
```

Then compare the two before pointing the service at the restored one:

```sql
select count(*), max(placed_at) from orders;
```

## Pages

- [Capacity](capacity.md)
