# CONTEXT — neon-reddit-db

- **purpose:** SQL-first Postgres 18 + Neon database layer for a Reddit-style clone. Schema, indexes, triggers, queries, seeds, benchmarks and verification; API/UI are out of scope for v1.
- **consumer-set / scope:** Sovereign (course student) — META project, serves null.
- **references-held:** (links, not copies)
  - repo: https://github.com/Adham7843/neon-reddit-db
  - authoritative design: `F:/Notes/Projects/GENERAL/project-workspace/docs/superpowers/specs/2026-11-27-neon-reddit-db-design.md`
  - phase 1 scope: `SPEC.md`
- **rules / hard-don'ts:** SQL-first numbered migrations; no ORM. DDL over direct/unpooled URL, app reads over pooled URL. No real connection strings in git. No destructive commands on the Neon `main` branch. `Projects/LEARN/webdev-reddit-clone` is a separate project and is not modified.
- **state:** work/ (editable) · output/ (evidence) · agent/ (runnable project agent).
- **kind:** LEARN
- **theme:** webdev
- **code home:** repo root (`db/`, `queries/`, `scripts/`, `src/`, `seed/`, `docs/`).
