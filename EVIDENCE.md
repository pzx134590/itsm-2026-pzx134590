---
lab7_ai_draft:
  source: instructor
  verdict: refuted
  slice: practice
  slice_sha256: fd55ad9aaebfb382484d237f4bd49165ab0fcc35b466052f3db4cd7bb586c901
  scylla_yaml_sha256: 5806b13274cf2500f400e389d3280996e4797d7a83131a08925d5a6522f92766
  reason: "events_by_actor convicted on n1, n2, n3: github-actions[bot], 10792 rows"
lab7_stress:
  image: scylladb/cassandra-stress:3.21.1
  command: 'write n=60000 cl=QUORUM -schema "replication(strategy=NetworkTopologyStrategy,replication_factor=3)" -rate threads=32 fixed=2000/s -node 172.28.70.11 -mode native cql3'
  op_rate: 1975
  p99_ms: 64.7
  p999_ms: 102.4
  max_ms: 138.0
---
<!-- ai-generated: 25% - captured the course checks and local outputs, then wrote the explanations against the spec. -->
# Lab 7 evidence

## AI draft

This uses the official no-AI path: `db/ai-model-proposal.cql` is an unchanged copy of the instructor schema. It
creates keyspace `instructor`, with `events_by_repo` partitioned by `repo` and `events_by_actor` partitioned by
`actor`; both cluster by `created_at` and `event_id`. After loading the practice slice and flushing all three
nodes, the database recorded the actor partition `github-actions[bot]` with 10,792 rows on each node. It did not
convict the repository table on this slice. The verdict is therefore `refuted`. Under D-05, the actor partition can
reach 12,000 rows and the repository partition 1,500, both beyond the 1,000-row threshold. The draft has no day or
bucket key, so it cannot bound either partition; this result is the baseline against which the bucketed model is
judged.

```text
itsmlab load 7 --keyspace-from db/ai-model-proposal.cql
instructor.events_by_repo: 66249 rows (the practice slice)
instructor.events_by_actor: 66249 rows (the practice slice)

itsmlab guardrails 7 --keyspace instructor
n1 (172.28.70.11): instructor.events_by_actor large_partitions partition 'github-actions[bot]' 10792 rows
n2 (172.28.70.12): instructor.events_by_actor large_partitions partition 'github-actions[bot]' 10792 rows
n3 (172.28.70.13): instructor.events_by_actor large_partitions partition 'github-actions[bot]' 10792 rows
convicted: instructor.events_by_actor
not convicted: instructor.events_by_repo
```

## Guardrails

Before flushing, the same query returned `(0 rows)` because ScyllaDB records large partitions when it writes an
SSTable. `itsmlab guardrails 7 --keyspace instructor` flushed the keyspace on each node; the row is local metadata,
so each replica reported its own copy. The count is the number of event rows in the bot's actor partition.

```text
docker compose -f ring/compose.yml exec n1 cqlsh -e "SELECT keyspace_name, table_name, partition_key, rows, partition_size FROM system.large_partitions WHERE keyspace_name = 'instructor' AND table_name = 'events_by_actor';"

 keyspace_name | table_name      | partition_key       | rows  | partition_size
---------------+-----------------+---------------------+-------+----------------
    instructor | events_by_actor | github-actions[bot] | 10792 |         714464

(1 rows)
```

## Model

Queries, written before the tables:

```sql
SELECT event_id FROM gh.events_by_repo WHERE repo = :repo AND day = :day AND bucket IN :buckets AND created_at >= :from_ts AND created_at < :to_ts
SELECT event_id FROM gh.events_by_actor WHERE actor = :actor AND day = :day AND bucket IN :buckets AND created_at >= :from_ts AND created_at < :to_ts
SELECT at, phase FROM gh.events_by_ticket WHERE ticket_id = :ticket_id
```

`events_by_repo` partitions on `(repo, day, bucket)` and clusters by `(created_at, event_id)`; `events_by_actor`
uses `(actor, day, bucket)` with the same clustering columns. The equality restrictions identify all partition
keys, `bucket IN :buckets` fans out to every bucket, and the timestamp range uses the first clustering column.
`event_id` as the second clustering column prevents two events at the same second from overwriting one another.
For D-05's 1,500 events per repository, B=4 gives 375 rows per bucket on average and a binomial standard deviation
of about 16.8; the 1,000-row threshold is about 37 standard deviations above the mean. For 12,000 events per actor,
B=32 also gives 375 on average, with a standard deviation of about 19.1; the threshold is about 33 standard
deviations above the mean. GH Archive event IDs are spread near-uniformly across these remainders, as the
DATA-SPEC's worked example describes. The `day` key bounds growth across days but divides nothing inside one
15-minute slice. Each read pays for 4 repository partitions or 32 actor partitions. `events_by_ticket` partitions
by `ticket_id` and clusters by `(at, phase)`; one ticket has at most four lifecycle rows, so it needs no bucket.

| table | partition key | clustering columns | B | rows per partition at D-05's bound | against 1,000 |
|---|---|---|---:|---:|---|
| `events_by_repo` | `(repo, day, bucket)` | `(created_at, event_id)` | 4 | 375 average; SD 16.8 | about 37 SD below |
| `events_by_actor` | `(actor, day, bucket)` | `(created_at, event_id)` | 32 | 375 average; SD 19.1 | about 33 SD below |
| `events_by_ticket` | `(ticket_id)` | `(at, phase)` | — | at most 4 | 996 rows of margin |

## CAP

```text
docker compose -f ring/compose.yml stop n2 n3
docker compose -f ring/compose.yml exec n1 nodetool status
UN 172.28.70.11
DN 172.28.70.12
DN 172.28.70.13

CONSISTENCY ONE; SELECT event_id FROM gh.events_by_actor WHERE actor = 'github-actions[bot]' AND day = '2025-01-15' AND bucket IN (0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31) AND created_at >= '2025-01-15 15:00:00+0000' AND created_at < '2025-01-15 15:00:02+0000';
45588038818
45588039013
45588038824
45588038153
45588039114
45588038155
45588038539
45588038220
45588038284
45588038670
45588038096
45588038448
45588038097
45588038325
45588038902
45588038776
45588038808
45588039128
45588039065
45588038682
45588038655
(21 rows)

CONSISTENCY QUORUM; same query
Cannot achieve consistency level for cl QUORUM. Requires 2, alive 1

cqlsh --request-timeout=90 -e "CREATE TABLE gh.cap_probe (pk int PRIMARY KEY);"
there is no raft quorum, total voters count 3, alive voters count 1

docker compose -f ring/compose.yml start n2 n3
docker compose -f ring/compose.yml exec n1 nodetool status
UN 172.28.70.11
UN 172.28.70.12
UN 172.28.70.13
```

At `ONE`, one live replica was enough to serve the read. `QUORUM` needed two of three replicas and correctly refused
with only one alive. The schema change is a control-plane operation coordinated by Raft; it waited for a majority
that could not form, then returned the server's `there is no raft quorum` message after its timeout. The data plane
could still serve a one-replica read while the control plane could not commit a schema change.

## Stress

```text
docker run --rm --network itsm-lab7_ring scylladb/cassandra-stress:3.21.1 write n=60000 cl=QUORUM -schema "replication(strategy=NetworkTopologyStrategy,replication_factor=3)" -rate threads=32 fixed=2000/s -node 172.28.70.11 -mode native cql3

Results:
Op rate                   :    1,975 op/s  [WRITE: 1,975 op/s]
Partition rate            :    1,975 pk/s  [WRITE: 1,975 pk/s]
Row rate                  :    1,975 row/s [WRITE: 1,975 row/s]
Latency mean              :    5.7 ms [WRITE: 5.7 ms]
Latency median            :    1.0 ms [WRITE: 1.0 ms]
Latency 95th percentile   :   28.7 ms [WRITE: 28.7 ms]
Latency 99th percentile   :   64.7 ms [WRITE: 64.7 ms]
Latency 99.9th percentile :  102.4 ms [WRITE: 102.4 ms]
Latency max               :  138.0 ms [WRITE: 138.0 ms]
```

The fixed rate sustained 1,975 writes/s, within 10% of 2,000/s, for 30 seconds with no errors. The p99 was
64.7 ms, while the maximum reached 138.0 ms: a small number of writes waited much longer than the typical
request, which the maximum preserves but p99 excludes. `-rate fixed=` measures latency from when an operation
should have started, so queueing behind a stall is counted instead of hidden as coordinated omission. `cl=QUORUM`
on RF 3 requires acknowledgements from two replicas for each write.
