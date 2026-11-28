# Curriculum

Learning sequence for the SQL-first Reddit database. Each step has a delivery artifact in this repo.

1. Extensions and identity — `db/migrations/0001`, `0002`. Deliverable: users table with CITEXT and constraints.
2. Communities and content — `db/migrations/0003`, `0004`. Deliverable: communities, posts, media and ltree paths.
3. Engagement and moderation — `db/migrations/0005`, `0006`. Deliverable: votes, saves, reports, append-only audit, notifications.
4. Indexes and access paths — `db/migrations/0007`. Deliverable: partial B-tree, GIN and GiST indexes.
5. Triggers and functions — `db/migrations/0008`. Deliverable: hot score, vote deltas, counter maintenance, batch refresh.
6. Query library — `queries/`. Deliverable: nine parameterized statements with documented plans.
7. Seeds and benchmarks — `seed/`. Deliverable: deterministic demo data and configurable synthetic load.
8. Verification — `scripts/verify.mjs`, `scripts/explain.mjs`. Deliverable: eight assertions and printed plans.
9. Neon workflow — `docs/NEON.md`, `docs/BRANCHING.md`. Deliverable: pooled/direct roles, branches, reset safety.
10. CI — `.github/workflows/db-ci.yml`. Deliverable: green pipeline on a local Postgres 18 service.

Practice loop per session: change a migration on a branch, reseed, run `db:verify` and `db:explain`,
record the observed plan in `work/session-notes.md`.
