-- ai-generated: 30% - Copilot helped draft the DDL; query keys and buckets checked against the lab spec.
CREATE KEYSPACE IF NOT EXISTS gh
  WITH replication = {'class': 'NetworkTopologyStrategy', 'datacenter1': 3};

CREATE TABLE IF NOT EXISTS gh.events_by_repo (
  repo text,
  day date,
  bucket int,
  created_at timestamp,
  event_id text,
  type text,
  actor text,
  org text,
  PRIMARY KEY ((repo, day, bucket), created_at, event_id)
) WITH CLUSTERING ORDER BY (created_at ASC, event_id ASC);

CREATE TABLE IF NOT EXISTS gh.events_by_actor (
  actor text,
  day date,
  bucket int,
  created_at timestamp,
  event_id text,
  type text,
  repo text,
  org text,
  PRIMARY KEY ((actor, day, bucket), created_at, event_id)
) WITH CLUSTERING ORDER BY (created_at ASC, event_id ASC);

CREATE TABLE IF NOT EXISTS gh.events_by_ticket (
  ticket_id text,
  at timestamp,
  phase text,
  priority text,
  state text,
  PRIMARY KEY (ticket_id, at, phase)
) WITH CLUSTERING ORDER BY (at ASC, phase ASC);
