# Session notes

## Phase 1 scaffold

- Read `SPEC.md` and the approved design before writing files.
- Built the zone files, migrations `0001`–`0008`, nine query files, the Node command surface, seeds,
  docs and CI in the order given by `SPEC.md`.
- No Neon credentials were available. Local verification used PostgreSQL 18.4 installed with scoop,
  running against the `neon_reddit_verify` database. Docker Desktop was installed but its daemon was
  not reachable in this session.
- DDL uses the direct/unpooled connection; reads use the pooled connection. For the local database
  both variables point at the same local instance.
- Migration runner tracks applied files in `schema_migrations` and wraps pending migrations in one
  transaction.
- `db:verify` assertions are wrapped in a transaction and rolled back so verification leaves the
  seeded data unchanged.
- Feed plan checks are soft warnings with the small demo seed; run the bench seed on a branch before
  treating a sequential scan as a regression.
