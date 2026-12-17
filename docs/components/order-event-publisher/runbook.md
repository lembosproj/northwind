# Runbook

## Which replica publishes

```bash
kubectl --namespace ordering get lease order-event-publisher -o jsonpath='{.spec.holderIdentity}'
```

## Republishing events

A consumer that lost events asks for them again by order id. Republishing marks the rows unpublished; the publisher
sends them again in order.

```sql
update outbox
set published_at = null
where payload ->> 'orderId' = '7d5b9a0e-4f43-4c4e-9a50-2e8c3a1d6f21';
```

> [!CAUTION]
> Republishing sends the events to every consumer, not only the one that asked. Tell the other squads first.
