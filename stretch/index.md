<!-- ai-generated: 20% - captured the local schema metadata and explained the generated index view. -->
# Secondary index view

Before creating the index, `gh_vnodes` had no views:

```text
SELECT keyspace_name, view_name, base_table_name
FROM system_schema.views WHERE keyspace_name = 'gh_vnodes';

(0 rows)
```

After applying `stretch/index.cql`:

```text
 keyspace_name | view_name                        | base_table_name
---------------+----------------------------------+------------------
     gh_vnodes | events_by_ticket_state_idx_index | events_by_ticket

(1 rows)
```

The index creates a materialized view named after the index with `_index` appended. Its base table is the copy of
`events_by_ticket`; `state` becomes the view's lookup key while the ticket table's primary key remains available
for clustering. This index lives in `gh_vnodes`, where tablets are disabled so RF 3 is valid on the one-rack ring.
