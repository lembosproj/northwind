# Capacity

Orders a day at the busiest hour, and the storage they take.

```mermaid
pie title Where the ledger's storage goes
    "orders and lines" : 58
    "order changes" : 27
    "outbox, published" : 11
    "indexes" : 4
```

| Month | Orders | Peak orders a minute | Storage used | Growth |
| --- | ---: | ---: | ---: | ---: |
| September | 1,120,400 | 1,940 | 312 GiB | |
| October | 1,206,800 | 2,110 | 331 GiB | 6.1% |
| November | 1,688,300 | 4,870 | 362 GiB | 9.4% |
| December, so far | 1,402,900 | 5,320 | 388 GiB | 7.2% |
