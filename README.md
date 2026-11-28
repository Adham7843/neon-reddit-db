# neon-reddit-db

SQL-first Postgres 18 + Neon database layer for a Reddit-style clone. Phase 1 delivers schema,
indexes, triggers, queries, seeds, benchmarks and verification tooling. The API server and UI are
out of scope.

## Prerequisites

- Node >= 20 (ESM, `pg` driver)
- PostgreSQL 18 locally, or a Neon project with pooled and direct connection strings
- `npm ci`

## Local setup

```sh
npm ci
cp .env.example .env.local
```

Set `DATABASE_URL` (pooled) and `DATABASE_URL_UNPOOLED` (direct) in `.env.local`. For a local
Postgres instance both values can point at the same database; for Neon they must be the two
distinct URLs from the Neon console.

```sh
npm run db:migrate
npm run db:seed
npm run db:verify
npm run db:explain
```

## Command surface

| Command | Action |
| --- | --- |
| `npm run db:migrate` | Apply pending migrations over the direct URL |
| `npm run db:status` | Show applied/pending migrations |
| `npm run db:seed` | Seed demo data |
| `npm run db:seed:bench -- --posts=50000 --comments=500000 --votes=2000000` | Seed benchmark data |
| `npm run db:verify` | Run all assertions |
| `npm run db:explain` | Print plans and flag feed `Seq Scan`s |
| `npm run db:refresh` | Run `refresh_hot_scores()` + `refresh_karma()` |
| `npm run db:reset [--force]` | Drop/recreate schema, migrate, seed demo |
| `npm run db:branch -- create\|delete <name>` | Neon branch helper |

## Rules

- Migrations, seeds, resets and multi-statement transactions use `DATABASE_URL_UNPOOLED`.
- App and read queries use `DATABASE_URL` (pooled).
- Never commit a real connection string. `.env.local` is git-ignored.
- Never run destructive commands against the Neon `main` branch without `--force`.

## Layout

`db/migrations/` — numbered forward-only DDL. `queries/` — parameterized SQL with access-path
annotations. `scripts/` — the Node command surface. `src/repos/` — thin query wrappers. `seed/` —
demo and benchmark data. `docs/` — schema, indexes, queries, Neon, branching, units. `work/` —
curriculum and session notes. `sources/` — pointers to external references.

## Reference

Authoritative design: `F:/Notes/Projects/GENERAL/project-workspace/docs/superpowers/specs/2026-11-27-neon-reddit-db-design.md`.
Phase 1 scope: `SPEC.md`.
