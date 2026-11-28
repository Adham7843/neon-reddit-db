# INDEXES

Indexes are defined in `db/migrations/0007_indexes.sql`. Feed and comment indexes are partial on
`deleted_at IS NULL` so soft-deleted rows never enter the sort path.

## Posts

| Index | Definition | Serves |
| --- | --- | --- |
| `idx_posts_sub_new` | `(subreddit_id, created_at DESC, id DESC) WHERE deleted_at IS NULL` | New feed |
| `idx_posts_sub_top` | `(subreddit_id, score DESC, id DESC) WHERE deleted_at IS NULL` | Top feed |
| `idx_posts_sub_hot` | `(subreddit_id, hot_score DESC, id DESC) WHERE deleted_at IS NULL` | Hot feed |
| `idx_posts_home_hot` | `(hot_score DESC, id DESC) WHERE deleted_at IS NULL` | Home hot (secondary path) |
| `idx_posts_search` | `GIN (search_vec)` | Full-text search |
| `idx_posts_title_trgm` | `GIN (title gin_trgm_ops)` | Fuzzy title search |
| `idx_posts_author` | `(author_id, created_at DESC)` | User profile |

## Comments

| Index | Definition | Serves |
| --- | --- | --- |
| `idx_comments_path` | `GIST (path)` | Ancestor / subtree queries |
| `idx_comments_post_score` | `(post_id, score DESC, created_at ASC) WHERE deleted_at IS NULL` | Top comments |
| `idx_comments_parent` | `(parent_id, created_at ASC)` | Direct replies |
| `idx_comments_author` | `(author_id, created_at DESC)` | User history |

## Other

- `subreddits`: unique `slug` (CITEXT) and `idx_subreddits_title_trgm` for autocomplete.
- `subreddit_members`: `idx_subreddit_members_user` `(user_id, subreddit_id)` for the home feed.
- `post_votes` / `comment_votes`: target-id index for recomputation and a `(user_id, created_at DESC)`
  history index.
- `notifications`: partial `(recipient_id, created_at DESC) WHERE is_read = false`.
- `reports`: `(subreddit_id, status, created_at DESC)`.
- `mod_actions`: `(subreddit_id, created_at DESC)`.

## Reading plans

`npm run db:explain` prints `EXPLAIN (ANALYZE, BUFFERS)` for the feeds, comment tree and search.
Feed plans should use an index scan rather than `Seq Scan on posts`. With the small demo seed the
planner may still choose a sequential scan; that is reported as a soft warning. Run
`npm run db:seed:bench -- --posts=50000 --comments=500000 --votes=2000000` on a Neon branch for
plans representative of production scale.
