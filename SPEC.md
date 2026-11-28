# SPEC — neon-reddit-db implementation (phase 1)

## Target
- Workspace: `F:/Notes/Projects/LEARN/neon-reddit-db` (new Orca repo `cd6d3c96-df08-4f52-adcb-843905149a8d`, GitHub `Adham7843/neon-reddit-db`, branch `main`).
- Authoritative design: `F:/Notes/Projects/GENERAL/project-workspace/docs/superpowers/specs/2026-11-27-neon-reddit-db-design.md` — read it fully before writing anything. It is an approved design, not a suggestion.

## What to build
A SQL-first Postgres 18 + Neon database layer for a Reddit-style clone. App server and UI are out of scope for v1.

Deliverables, in this order:
1. Zone files: `README.md`, `_ZONE.md`, `CONTEXT.md`, `AGENTS.md`, `.env.example` (placeholders only), `.gitignore` (must ignore `.env.local`).
2. `db/migrations/0001_extensions_and_helpers.sql` through `0008_views_functions.sql`, exactly per design §7–§9: extensions (`ltree`, `pg_trgm`, `citext`, `pgcrypto`), identity, communities, content, engagement, moderation/notifications, indexes, views/functions/triggers.
3. `queries/` — the nine `.sql` files in design §10, parameterized and annotated with access path and EXPLAIN expectation.
4. `scripts/` — `migrate.mjs`, `seed.mjs`, `verify.mjs`, `explain.mjs`, `reset.mjs`, `refresh.mjs`, `branch.mjs`; `package.json` with the command surface from §10.1 (Node >= 20, ESM, `pg` driver).
5. `seed/demo.sql` and `seed/bench.sql` per §11.
6. `docs/SCHEMA.md`, `INDEXES.md`, `QUERIES.md`, `NEON.md`, `BRANCHING.md`, `UNITS.md`.
7. `work/curriculum.md`, `work/session-notes.md`, `sources/manifest.md`, `prompts/`, `output/.gitkeep`.
8. `.github/workflows/db-ci.yml` — Postgres 18 service container, `npm ci`, migrations, demo seed, `db:verify`; no Neon secret in CI.

## Hard rules
- Migrations and DDL use the direct/unpooled URL; app/read queries use the pooled URL. Never put a real connection string in git.
- Do not run destructive DB commands against a production/main Neon branch. No Neon credentials are available in this workspace — implement and verify against local Postgres or document the exact blocker.
- Do not modify `Projects/LEARN/webdev-reddit-clone`; this is a separate project.
- No comments of any kind in code or docs beyond the SQL annotations the design explicitly requires; no Orca worktree comments; no Notion comments.
- One initial commit and push of the scaffold are authorised so the repo is not empty. No other commits or pushes without asking.
- Use `orca skills get orca-cli` / `orca skills get orchestration` if an Orca command is needed; never guess commands.

## Evidence that proves done
- Every file listed above exists; migrations are numbered 0001–0008 and query files number nine.
- `npm run db:verify` and `npm run db:explain` outcomes reported (pass/fail with exact output).
- If verification is blocked (no local Postgres or no Neon URL), report the precise blocker instead of claiming success.
- Report what was committed and pushed in the initial commit.

A non-zero exit is a failure unless it is the deliberate "blocked" diagnostic, which must be reported as a blocker.
