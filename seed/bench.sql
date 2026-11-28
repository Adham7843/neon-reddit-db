INSERT INTO users (username, email)
SELECT 'bench_user_' || g, 'bench_user_' || g || '@example.com'
FROM generate_series(1, 100) g
ON CONFLICT (username) DO NOTHING;

INSERT INTO subreddits (slug, title, creator_id)
SELECT 'bench_' || g, 'Benchmark Community ' || g, 1
FROM generate_series(1, 10) g
ON CONFLICT (slug) DO NOTHING;

INSERT INTO posts (subreddit_id, author_id, type, title, body, created_at, score)
SELECT
    s.id,
    u.id,
    CASE WHEN g % 5 = 0 THEN 'link' ELSE 'text' END,
    'Benchmark post ' || g,
    'Synthetic benchmark body for full text search ' || g,
    now() - (g % 10000) * interval '1 minute',
    (g % 1000) - 500
FROM generate_series(1, {{posts}}) g
JOIN subreddits s ON s.slug = ('bench_' || (((g - 1) % 10) + 1))::citext
JOIN users u ON u.username = ('bench_user_' || (((g - 1) % 100) + 1))::citext;

WITH numbered_posts AS (
    SELECT id, row_number() OVER (ORDER BY created_at) AS rn FROM posts
)
INSERT INTO comments (post_id, author_id, parent_id, body)
SELECT p.id, u.id, NULL, 'benchmark root comment ' || g
FROM generate_series(1, {{comments}} / 2) g
JOIN numbered_posts p ON p.rn = ((g - 1) % {{posts}}) + 1
JOIN users u ON u.username = ('bench_user_' || ((g % 100) + 1))::citext;

WITH numbered_roots AS (
    SELECT id, post_id, row_number() OVER (ORDER BY id) AS rn
    FROM comments
    WHERE parent_id IS NULL
)
INSERT INTO comments (post_id, author_id, parent_id, body)
SELECT r.post_id, u.id, r.id, 'benchmark nested comment ' || g
FROM generate_series(1, {{comments}} / 2) g
JOIN numbered_roots r ON r.rn = ((g - 1) % ({{comments}} / 2)) + 1
JOIN users u ON u.username = ('bench_user_' || ((g % 100) + 1))::citext;

WITH numbered_posts AS (
    SELECT id, row_number() OVER (ORDER BY created_at) AS rn FROM posts
)
INSERT INTO post_votes (user_id, post_id, value)
SELECT u.id, p.id, CASE WHEN g % 3 = 0 THEN -1 ELSE 1 END
FROM generate_series(1, {{votes}}) g
JOIN numbered_posts p ON p.rn = ((g - 1) % {{posts}}) + 1
JOIN users u ON u.username = ('bench_user_' || ((((g - 1) / {{posts}}) % 100) + 1))::citext
ON CONFLICT (user_id, post_id) DO NOTHING;

SELECT refresh_hot_scores();
SELECT refresh_karma();
ANALYZE;
