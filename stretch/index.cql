-- ai-generated: 30% - adapted the course index example to the ticket table and tested the generated view.
-- Stretch 3 (DATA-SPEC.md D-23): a secondary index is a materialized view. An example to start stretch/index.cql from;
-- Your keyspace of db/schema.cql (D-03: tablets, RF 3) refuses an index on the one-rack ring:
--   "Materialized views and secondary indexes are not supported on the keyspace '...': The keyspace '...' is
--    required to be RF-rack-valid. That condition is violated for DC 'datacenter1': RF=3 vs. rack count=1."
-- so the index goes on a copy of one of your tables in a keyspace with tablets disabled. The checker applies this file
-- on its own ring and looks for the index's view in system_schema.views; keep IF NOT EXISTS, so applying it twice
-- is harmless.
--
--   docker compose -f ring/compose.yml exec n1 cqlsh -e "SELECT keyspace_name, view_name, base_table_name FROM system_schema.views;"
--   docker compose -f ring/compose.yml exec -T n1 cqlsh < stretch/index.cql
--   docker compose -f ring/compose.yml exec n1 cqlsh -e "SELECT keyspace_name, view_name, base_table_name FROM system_schema.views;"

CREATE KEYSPACE IF NOT EXISTS gh_vnodes
  WITH replication = {'class': 'NetworkTopologyStrategy', 'datacenter1': 3}
  AND tablets = {'enabled': false};

CREATE TABLE IF NOT EXISTS gh_vnodes.events_by_ticket (
  ticket_id text,
  at timestamp,
  phase text,
  priority text,
  state text,
  PRIMARY KEY (ticket_id, at, phase)
);

CREATE INDEX IF NOT EXISTS events_by_ticket_state_idx
  ON gh_vnodes.events_by_ticket (state);
