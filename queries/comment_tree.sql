-- Access path: idx_comments_path (GiST) for the ltree ancestor predicate,
-- idx_comments_post_score for the whole-post variant.
-- EXPLAIN expectation: Bitmap Index Scan using idx_comments_path; no Seq Scan on comments.
SELECT c.id, c.post_id, c.parent_id, c.path, c.depth, c.body, c.score, c.created_at,
       u.username AS author_username
FROM comments c
JOIN users u ON u.id = c.author_id
WHERE c.post_id = $1::uuid
  AND c.deleted_at IS NULL
  AND c.path <@ $2::ltree
ORDER BY c.path;

-- Top 3 replies per parent variant.
-- Access path: idx_comments_post_score with a WindowAgg over parent_id.
-- EXPLAIN expectation: Index Scan using idx_comments_post_score; no Seq Scan on comments.
SELECT id, post_id, parent_id, path, depth, body, score, created_at
FROM (
    SELECT c.id, c.post_id, c.parent_id, c.path, c.depth, c.body, c.score, c.created_at,
           row_number() OVER (PARTITION BY c.parent_id ORDER BY c.score DESC, c.created_at ASC) AS rn
    FROM comments c
    WHERE c.post_id = $1::uuid
      AND c.deleted_at IS NULL
) ranked
WHERE rn <= 3
ORDER BY parent_id NULLS FIRST, score DESC, created_at ASC;
