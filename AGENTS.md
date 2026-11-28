# neon-reddit-db - Project Brief

> Read `CONTEXT.md` first (purpose, references, rules), then `_ZONE.md` (identity). The vault law
> lives at `F:\Notes\01-Note-Management\agents\architecture-steward\VAULT-RULES.md`; Orca is the
> default work surface (`orca repo add --path "<abs>" --kind git --json`, then
> `orca worktree activate --worktree path:"<abs>" --json`). Resolve before building or installing.

## What this is

LEARN project (kind LEARN, theme webdev, META). A self-contained learning and reference database:
Postgres 18 on Neon, SQL-first numbered migrations, a documented query library with `EXPLAIN`
evidence, seeds, benchmarks and automated verification. The app server and UI are out of scope.

## How to work here

1. Read `SPEC.md` and the authoritative design in `sources/manifest.md` before touching code.
2. Follow the phase order: zone files, migrations, queries, scripts, seeds, docs, CI.
3. DDL, seeds, resets and transactions use `DATABASE_URL_UNPOOLED`; reads use `DATABASE_URL`.
4. Never commit secrets. `.env.local` is git-ignored; `.env.example` holds placeholders only.
5. Verify locally with `npm run db:verify` and `npm run db:explain` before pushing.
6. Reference the library by pointer (LAW-4) — never vendor copies.
