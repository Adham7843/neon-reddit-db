# QUERIES

Nine parameterized `.sql` files in `queries/`. Each file carries SQL annotations naming its access
path and expected `EXPLAIN` result. `src/repos/` wraps the files without duplicating SQL.

| File | Parameters | Access path |
| --- | --- | --- |
| `feed_new.sql` | subreddit, cursor timestamp, cursor uuid, limit | `idx_posts_sub_new` |
| `feed_top.sql` | subreddit, cursor score, cursor uuid, limit | `idx_posts_sub_top` |
| `feed_hot.sql` | subreddit, cursor hot score, cursor uuid, limit | `idx_posts_sub_hot` |
| `feed_home.sql` | user, cursor hot score, cursor uuid, limit | `idx_subreddit_members_user` + `idx_posts_sub_hot` |
| `post_detail.sql` | post uuid, caller user | `posts_pkey` + parent PKs + vote PK |
| `comment_tree.sql` | post uuid, ancestor ltree | `idx_comments_path`; variant uses `idx_comments_post_score` |
| `vote_post.sql` | user, post uuid, value (-1/1) | `post_votes_pkey` upsert + delta trigger |
| `search_posts.sql` | search phrase, limit | `idx_posts_search` + `ts_rank` |
| `autocomplete_subreddits.sql` | prefix | trigram GIN + `similarity` |

## Keyset pagination

Never use `OFFSET`. The cursor is the pair `(sort_key, id)`. Filter with
`(sort_key, id) < ($cursor_key, $cursor_id)`, order by `sort_key DESC, id DESC`, and seed the next
page with the last row of the current page. The `id` tiebreak keeps ordering total when many rows
share a sort key. `npm run db:verify` checks that pages have no duplicates and no gaps.

## Vote arithmetic

`vote_post.sql` is an atomic `INSERT … ON CONFLICT DO UPDATE`. The `vote_delta` trigger converts
the change into a score delta, so a flip from `+1` to `-1` subtracts 2 without any client-side
arithmetic.

## Search and autocomplete

Search uses `websearch_to_tsquery('english', $1)` against the generated `search_vec`, ordered by
`ts_rank` with `hot_score` as tiebreak. Autocomplete uses pg_trgm `similarity` and the `%` operator,
limited to ten subreddits.
