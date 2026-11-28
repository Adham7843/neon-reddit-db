# SCHEMA

Postgres 18 schema for the six Reddit domains. All tables use `TIMESTAMPTZ NOT NULL DEFAULT now()`
for timestamps unless noted. Forward-only migrations live in `db/migrations/0001`–`0008`.

## Extensions

`ltree` (comment paths), `pg_trgm` (slug/title similarity), `citext` (case-insensitive
username/email/slug), `pgcrypto` (future hashing needs). `uuidv7()` is native on Postgres 18;
`pg_stat_statements` is provided by Neon but is not created by a migration so CI stays portable.

## Tables

| Table | Key | Notes |
| --- | --- | --- |
| `users` | `BIGINT IDENTITY` | `username`/`email` CITEXT unique; username 3–32; email format check; cached `karma`. |
| `subreddits` | `BIGINT IDENTITY` | `slug` CITEXT unique; visibility check; cached `member_count`. |
| `subreddit_members` | `(subreddit_id, user_id)` | role check: member/moderator/admin. |
| `subreddit_bans` | `(subreddit_id, user_id)` | `expires_at` null means permanent. |
| `posts` | `UUID DEFAULT uuidv7()` | type check; denormalized `score`, `comment_count`, `hot_score`; generated `search_vec`; soft delete. |
| `post_media` | `BIGINT IDENTITY` | external storage URL only; no blobs in Postgres. |
| `comments` | `BIGINT IDENTITY` | `parent_id`, trigger-maintained `path LTREE` and `depth`; soft delete. |
| `post_votes` | `(user_id, post_id)` | `value` in (-1, 1). |
| `comment_votes` | `(user_id, comment_id)` | `value` in (-1, 1). |
| `saved_posts` | `(user_id, post_id)` | bookmark edge. |
| `reports` | `BIGINT IDENTITY` | exclusive arc: exactly one of `post_id` / `comment_id`. |
| `mod_actions` | `BIGINT IDENTITY` | append-only audit; UPDATE/DELETE raises. |
| `notifications` | `BIGINT IDENTITY` | type check: post_reply/comment_reply/mention. |

## Integrity inside the database

- `comments_before_insert` assigns the identity id when absent, derives `path` and `depth`, and
  rejects a parent from a different post.
- `posts_before_write` recomputes `hot_score` when `score` or `created_at` changes.
- `vote_delta` applies `+value` on insert, `+NEW.value-OLD.value` on update and `-OLD.value` on
  delete to `posts.score` / `comments.score`; post votes also refresh `hot_score`.
- `comment_count_delta` tracks visible → deleted and deleted → visible transitions.
- `member_count_delta` maintains `subreddits.member_count`.
- `mod_actions_append_only` blocks UPDATE and DELETE.
- `refresh_hot_scores()` and `refresh_karma()` are batch maintenance functions invoked by
  `npm run db:refresh`.
