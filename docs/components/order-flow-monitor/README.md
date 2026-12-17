# order-flow-monitor

Watches the order stream for stalls: an order placed and not handed off in time. It is experimental and has no spec
yet, so Lembos has not placed it anywhere.

| Stall | Detected when | Reported to |
| --- | --- | --- |
| Not handed off | Placed more than 2 hours ago, no `OrderHandedOff` | Ordering Squad channel |
| Amended too often | More than 10 amendments in an hour | Ordering Squad channel |

- [x] Reads the stream in sandbox
- [ ] A spec, so it can be placed
- [ ] Alerts in prod
