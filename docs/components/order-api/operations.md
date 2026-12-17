# Operations

## Scaling

The service holds no state, so it scales on CPU. The autoscaler keeps each replica near 60% of its request.

```yaml
autoscaling:
  minReplicas: 3
  maxReplicas: 12
  targetCPUUtilizationPercentage: 60
```

## A request is slow

Find the trace by the request id the client received in `X-Request-Id`:

```bash
curl -s "https://tempo.northwind.internal/api/traces?tags=request.id%3D8f14e45f" | jq '.traces[0].rootTraceName'
```

> [!NOTE]
> Requests from the checkout funnel carry the basket id as `X-Basket-Id`, which finds every request one customer made.
