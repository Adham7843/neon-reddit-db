# BRANCHING

Neon branches are the reset mechanism. Migrations are forward-only; a throwaway branch is created
from `main`, schema changes are applied and verified there, then the branch is deleted.

## Workflow

1. `npm run db:branch -- create feature-x` (requires `NEON_API_KEY` and a real `NEON_PROJECT_ID`).
2. Point `.env.local` at the branch's pooled and direct URLs.
3. `npm run db:migrate`, `npm run db:seed`, `npm run db:verify`, `npm run db:explain`.
4. Keep the branch while the change is under review; delete it with
   `npm run db:branch -- delete feature-x` once merged.

## Local reset

`npm run db:reset` drops and recreates the `public` schema, reapplies all migrations and seeds demo
data. It refuses to run when the direct URL points at a `.neon.tech` host and `NEON_BRANCH=main`
unless `--force` is passed. Against a local Postgres instance the guard does not apply.

## Bench seeds

`npm run db:seed:bench -- --posts=50000 --comments=500000 --votes=2000000` substitutes the flags
into `seed/bench.sql`. Run it only on a dev branch: the full-scale seed can exceed free-tier compute
and storage limits. Lower the numbers when iterating, then run `npm run db:explain` on that branch.

## Safety

- Never run `db:reset` against production or the Neon `main` branch.
- Never commit `.env.local`; rotate any credential that appears in git history.
- CI uses a local `postgres:18` service and needs no Neon secret.
