# NEON

## Provisioning

1. Install or verify the Neon CLI (`neon`; older installs use `neonctl`). Run `neon --version` and
   record the exact command used, then `neon auth` (browser flow).
2. Create project `neon-reddit-db` with Postgres **18** in region **aws-eu-central-1** (Frankfurt).
   Region is permanent and selected at creation.
3. Copy the two connection strings from the console: the `-pooler` URL is `DATABASE_URL`, the
   direct URL is `DATABASE_URL_UNPOOLED`.
4. Put both in `.env.local` (git-ignored). Commit only `.env.example` with placeholders.
5. Keep `main` as the stable branch; create a `dev` branch for experimentation.

## Connection roles

- Migrations, seeds, resets and multi-statement transactions use `DATABASE_URL_UNPOOLED`. DDL is
  not safe to rely on through PgBouncer.
- App and read queries use `DATABASE_URL` (pooled). The `pg` Pool uses unnamed prepared statements,
  which is PgBouncer-safe.

## Operational notes

- Scale-to-zero causes a cold start on the first connection after inactivity; allow for extra
  latency in the first query and do not treat it as an application error.
- Autoscaling computes scale with compute size changes; run benchmark seeds on a branch and watch
  the compute limits of the free tier.
- `pg_stat_statements` is preloaded on Neon. Verify with `SELECT * FROM pg_extension;` and use it to
  find high-total-time queries before adding indexes.
- Track cache-hit ratio with `SELECT blks_hit, blks_read FROM pg_stat_database WHERE datname = current_database();`.
  A low hit ratio on hot feeds usually means a missing partial index or a cold compute.
- No Neon API key or connection string belongs in git or in CI. `npm run db:branch` reports a
  precise blocker when `NEON_API_KEY` / `NEON_PROJECT_ID` are absent.
