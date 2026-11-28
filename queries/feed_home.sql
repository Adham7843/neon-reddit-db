-- Access path: idx_subreddit_members_user for the caller's memberships, then idx_posts_sub_hot per subreddit.
-- EXPLAIN expectation: Nested Loop with Index Scan on idx_subreddit_members_user and idx_posts_sub_hot; no Seq Scan on posts.
SELECT p.id, p.subreddit_id, p.author_id, p.type, p.title, p.body, p.url,
       p.score, p.comment_count, p.hot_score, p.created_at
FROM subreddit_members m
JOIN posts p ON p.subreddit_id = m.subreddit_id
WHERE m.user_id = $1::bigint
  AND p.deleted_at IS NULL
  AND (p.hot_score, p.id) < ($2::double precision, $3::uuid)
ORDER BY p.hot_score DESC, p.id DESC
LIMIT $4::int;
