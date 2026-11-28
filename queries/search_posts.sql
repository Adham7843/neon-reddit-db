-- Access path: idx_posts_search (GIN on search_vec), then ts_rank sort.
-- EXPLAIN expectation: Bitmap Index Scan using idx_posts_search; no Seq Scan on posts.
SELECT p.id, p.title, p.body, p.score, p.hot_score, p.created_at,
       s.id AS subreddit_id, s.slug AS subreddit_slug,
       ts_rank(p.search_vec, websearch_to_tsquery('english', $1::text)) AS rank
FROM posts p
JOIN subreddits s ON s.id = p.subreddit_id
WHERE p.search_vec @@ websearch_to_tsquery('english', $1::text)
  AND p.deleted_at IS NULL
ORDER BY rank DESC, p.hot_score DESC, p.id DESC
LIMIT $2::int;
