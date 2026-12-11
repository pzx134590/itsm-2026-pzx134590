<!-- ai-generated: 20% - captured the Prometheus query and explained the shard labels. -->
# Shard per core

On the throwaway ring, n3 ran with `--smp 2`; n1 and n2 stayed at one shard. I queried Prometheus with:

```promql
group by (instance, shard) (scylla_reactor_utilization)
```

Result:

```text
{instance="n1:9180", shard="0"} 1
{instance="n2:9180", shard="0"} 1
{instance="n3:9180", shard="0"} 1
{instance="n3:9180", shard="1"} 1
```

The `shard` label confirms one application shard per core: the two-core n3 exports shards 0 and 1, while each
one-core node exports only shard 0. I removed the throwaway ring and restored the original one-shard ring.
