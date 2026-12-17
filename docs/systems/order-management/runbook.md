# Runbook

> [!CAUTION]
> Never delete rows from the outbox to clear a backlog. Each row is an event a consumer is waiting for; deleting it
> loses the event for good.

## Alerts

| Alert | Fires when | Severity | Likely cause | First step | Escalate to |
| --- | --- | --- | --- | --- | --- |
| `OrdersApiErrorBudgetBurn` | 25% of the budget is spent in 1 hour | Page | A bad release, or `orders-db` failing over | Check the last release, roll back if it is new | Ordering Squad lead |
| `OrdersApiLatencyHigh` | 99th percentile above 600 ms for 10 minutes | Ticket | Slow queries, a missing index | Read the slow query log | Ordering Squad |
| `OutboxLagHigh` | Oldest unpublished row older than 30 seconds | Page | The publisher is stopped or the stream refuses writes | Check the publisher's pods and logs | Runtime Squad if the stream is down |
| `OrdersDbStorageLow` | Under 15% free | Ticket | Growth, or an unvacuumed table | Check table sizes | Runtime Squad |

## The outbox is behind

1. See how far behind it is:

   ```sql
   select count(*) as waiting,
          now() - min(created_at) as oldest
   from outbox
   where published_at is null;
   ```

2. Check the publisher is running:

   ```bash
   kubectl --namespace ordering get pods --selector app=order-event-publisher
   kubectl --namespace ordering logs deployment/order-event-publisher --since 15m
   ```

3. If the pods are running and the log shows refused writes, the stream is the problem. Page the Runtime Squad.

- [x] Lag measured
- [x] Publisher pods checked
- [ ] Stream checked by Runtime Squad

## Rolling back a release

Releases are rolled back from Lembos, not with `kubectl`: open the release on the system's **Releases** tab and choose
the version before it. The rollback is a release of its own, so it shows in the audit trail.
