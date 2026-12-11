<!-- ai-generated: 20% - recorded and explained the local vector query result. -->
# Vector search result

Query:

```sql
SELECT ticket_id, title FROM vec.tickets
ORDER BY embedding ANN OF [0.9, 0.1, 0.0] LIMIT 2;
```

Result from `cqlsh`:

```text
 ticket_id | title
-----------+---------------------------------
       T-2 |                Password expired
       T-1 | Cannot log in to the VPN portal

(2 rows)
```
