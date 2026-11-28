-- Access path: idx_posts_sub_top (partial index on subreddit_id, score DESC, id DESC).
-- EXPLAIN expectation: Index Scan using idx_posts_sub_top; no Seq Scan on posts.
SELECT p.id, p.subreddit_id, p.author_id, p.type, p.title, p.body, p.url,
       p.score, p.comment_count, p.hot_score, p.is_pinned, p.is_locked, p.created_at
FROM posts p
WHERE p.subreddit_id = $1::bigint
  AND p.deleted_at IS NULL
  AND (p.score, p.id) < ($2::int, $3::uuid)
ORDER BY p.score DESC, p.id DESC
LIMIT $4::int;
