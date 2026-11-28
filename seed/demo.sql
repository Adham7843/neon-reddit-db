TRUNCATE TABLE notifications, mod_actions, reports, saved_posts, comment_votes, post_votes, comments, post_media, posts, subreddit_bans, subreddit_members, subreddits, users RESTART IDENTITY CASCADE;

INSERT INTO users (username, email)
SELECT 'user_' || g, 'user_' || g || '@example.com'
FROM generate_series(1, 20) g;

INSERT INTO subreddits (slug, title, description, creator_id)
VALUES
    ('webdev', 'Web Development', 'Building for the web', 1),
    ('postgres', 'PostgreSQL', 'Database engineering', 2),
    ('linux', 'Linux', 'Systems and tooling', 3),
    ('gamedev', 'Game Development', 'Engines and design', 4),
    ('career', 'Career Advice', 'Work and study', 5);

INSERT INTO subreddit_members (subreddit_id, user_id, role)
SELECT s.id, u.id, CASE WHEN u.id <= 2 THEN 'moderator' ELSE 'member' END
FROM subreddits s
CROSS JOIN users u
WHERE (u.id - 1) % 5 = s.id - 1 OR s.id = 1
ON CONFLICT DO NOTHING;

INSERT INTO posts (subreddit_id, author_id, type, title, body, url, created_at)
SELECT
    ((g - 1) % 5) + 1,
    ((g - 1) % 20) + 1,
    CASE WHEN g % 7 = 0 THEN 'link' ELSE 'text' END,
    CASE WHEN g = 1 THEN 'Postgres 18 query planner guide' ELSE 'Demo post ' || g END,
    CASE WHEN g = 1 THEN 'Tuning the planner with EXPLAIN ANALYZE and Neon branching' ELSE 'Body text for demo post ' || g END,
    CASE WHEN g % 7 = 0 THEN 'https://example.com/post/' || g END,
    now() - (101 - g) * interval '1 hour'
FROM generate_series(1, 100) g;

INSERT INTO comments (post_id, author_id, body)
SELECT p.id, ((p.rn - 1) % 20) + 1, 'root comment number ' || p.rn
FROM (
    SELECT id, row_number() OVER (ORDER BY created_at) AS rn
    FROM posts
) p;

INSERT INTO comments (post_id, author_id, parent_id, body)
SELECT c.post_id, ((c.id % 20) + 1), c.id, 'reply number ' || c.id
FROM comments c
WHERE c.parent_id IS NULL;

INSERT INTO comments (post_id, author_id, parent_id, body)
SELECT c.post_id, (((c.id * 3) % 20) + 1), c.id, 'nested reply ' || c.id
FROM comments c
WHERE c.depth = 1;

INSERT INTO post_votes (user_id, post_id, value)
SELECT ((p.rn - 1) % 20) + 1, p.id, 1
FROM (
    SELECT id, row_number() OVER (ORDER BY created_at) AS rn
    FROM posts
) p
ON CONFLICT DO NOTHING;

INSERT INTO post_votes (user_id, post_id, value)
SELECT (((p.rn + 2) % 20) + 1), p.id, CASE WHEN p.rn % 4 = 0 THEN -1 ELSE 1 END
FROM (
    SELECT id, row_number() OVER (ORDER BY created_at) AS rn
    FROM posts
) p
ON CONFLICT DO NOTHING;

INSERT INTO comment_votes (user_id, comment_id, value)
SELECT ((c.id % 20) + 1), c.id, CASE WHEN c.id % 5 = 0 THEN -1 ELSE 1 END
FROM comments c
WHERE c.depth = 0
ON CONFLICT DO NOTHING;

INSERT INTO saved_posts (user_id, post_id)
SELECT ((g % 20) + 1), p.id
FROM generate_series(1, 10) g
JOIN posts p ON p.id = (SELECT id FROM posts ORDER BY created_at OFFSET g - 1 LIMIT 1)
ON CONFLICT DO NOTHING;

INSERT INTO post_media (post_id, storage_url, mime_type, width, height)
SELECT p.id, 'https://cdn.example.com/media/' || p.id || '.png', 'image/png', 1200, 800
FROM posts p
WHERE p.type = 'link';

INSERT INTO notifications (recipient_id, actor_id, type, post_id, comment_id)
SELECT
    ((g % 20) + 1),
    (((g + 3) % 20) + 1),
    CASE WHEN g % 2 = 0 THEN 'comment_reply' ELSE 'post_reply' END,
    (SELECT id FROM posts ORDER BY created_at OFFSET g - 1 LIMIT 1),
    (SELECT id FROM comments ORDER BY id OFFSET g - 1 LIMIT 1)
FROM generate_series(1, 20) g;

SELECT refresh_hot_scores();
SELECT refresh_karma();
ANALYZE;
