-- Access path: posts_pkey for the post, users_pkey and subreddits_pkey for its parents,
-- post_votes_pkey for the caller's vote, post_media.post_id via the FK-driven scan.
-- EXPLAIN expectation: Index Scan using posts_pkey; no Seq Scan on posts.
SELECT p.id, p.title, p.body, p.url, p.type, p.score, p.comment_count, p.hot_score,
       p.created_at, p.deleted_at,
       u.id AS author_id, u.username AS author_username, u.karma AS author_karma,
       s.id AS subreddit_id, s.slug AS subreddit_slug, s.title AS subreddit_title,
       COALESCE(md.media, '[]'::json) AS media,
       v.value AS caller_vote
FROM posts p
JOIN users u ON u.id = p.author_id
JOIN subreddits s ON s.id = p.subreddit_id
LEFT JOIN post_votes v ON v.post_id = p.id AND v.user_id = $2::bigint
LEFT JOIN LATERAL (
    SELECT json_agg(json_build_object(
               'id', pm.id, 'url', pm.storage_url, 'mime_type', pm.mime_type,
               'width', pm.width, 'height', pm.height, 'position', pm.position
           ) ORDER BY pm.position) AS media
    FROM post_media pm
    WHERE pm.post_id = p.id
) md ON true
WHERE p.id = $1::uuid;
