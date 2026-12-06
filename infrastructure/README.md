# Infrastructure boundary

This directory will contain reviewed database migrations, row-level-security
policies, deployment configuration, and operational assets as those milestones
are implemented.

The initial PostgreSQL schema lives under `database/`. It uses a dedicated
`dalil` schema with row-level security enabled and client policies reserved for
the authentication milestone. Authentication integration and vector storage
are later milestones.

Run the SQL files in order as a PostgreSQL superuser on a disposable empty
database. The smoke test creates and switches to a temporary test role inside
its transaction:

```powershell
psql -X -v ON_ERROR_STOP=1 -d dalil_dev -f infrastructure/database/001_initial.sql -f infrastructure/database/seed.sql -f infrastructure/database/smoke.sql
```

The seed uses two synthetic users. The smoke test checks foreign keys, chunk
uniqueness, scoped deletion, and zero row visibility for an ordinary role with
temporary read grants. It rolls back its test writes and role changes.

## Day 9 migration review

Use an empty local database and synthetic data for two users. Review these
checks with the initial migration and seed data:

1. Apply the migration to an empty database. Seed both users and their
   documents, chunks, conversations, and messages. Include fixtures for
   evaluation and audit records.
2. Verify that a chunk belongs to its document's owner and a message belongs
   to its conversation's owner. A foreign key enforces that the parent exists.
   If a child also stores an owner ID, check that the parent and child owner
   IDs must agree.
3. Reject duplicate chunk positions within a document. Allow the same
   position in different documents. Index the columns used for parent lookups
   where an existing index does not already cover them.
4. Delete a document and confirm that its chunks are removed. Verify that the
   other user's records survive. Record a separate retention decision for
   audit events before adding account deletion.
5. Verify that client access stays closed until grants and row-level security
   policies have been reviewed and tested with distinct user identities.

See the [initial data model](../docs/ARCHITECTURE.md#initial-data-model) and
[Supabase row-level security guidance](https://supabase.com/docs/guides/database/postgres/row-level-security).
