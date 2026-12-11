-- ai-generated: 25% - adapted the course example and verified the vector query on the local ring.
-- Stretch 1 (DATA-SPEC.md D-21): an example to start stretch/vector/vector.cql from - a table with a vector<float, N>
-- column, its vector index and sample rows, then save it as
-- stretch/vector/vector.cql and apply it:
--   docker compose -f ring/compose.yml -f stretch/vector/compose.override.yml exec -T n1 cqlsh < stretch/vector/vector.cql
--
-- A keyspace of D-03's kind (NetworkTopologyStrategy, RF 3, tablets) accepts a vector index - unlike a secondary
-- index (Stretch 3) - and cqlsh prints a warning that it is not RF-rack-valid; that is expected on a one-rack ring.

CREATE KEYSPACE IF NOT EXISTS vec
  WITH replication = {'class': 'NetworkTopologyStrategy', 'datacenter1': 3};

-- Each row is a sample ticket; the vector axes represent access, network and hardware issue similarity.
CREATE TABLE IF NOT EXISTS vec.tickets (
  ticket_id text PRIMARY KEY,
  title text,
  embedding vector<float, 3>             -- axes: access, network, hardware
);

CREATE CUSTOM INDEX IF NOT EXISTS tickets_embedding_idx ON vec.tickets (embedding) USING 'vector_index'
  WITH OPTIONS = {'similarity_function': 'COSINE'};

INSERT INTO vec.tickets (ticket_id, title, embedding) VALUES ('T-1', 'Cannot log in to the VPN portal', [0.7, 0.7, 0.0]);
INSERT INTO vec.tickets (ticket_id, title, embedding) VALUES ('T-2', 'Password expired', [1.0, 0.0, 0.1]);
INSERT INTO vec.tickets (ticket_id, title, embedding) VALUES ('T-3', 'Docking station gives no signal', [0.0, 0.1, 1.0]);

-- Then, once .../api/v1/indexes says "SERVING" with your row count (about a second for a few rows), the query of
-- transcript.md - LIMIT is required, from 1 to 1000:
-- SELECT ticket_id, title FROM vec.tickets ORDER BY embedding ANN OF [0.9, 0.1, 0.0] LIMIT 2;
