-- Access path: idx_subreddits_title_trgm (GIN, title gin_trgm_ops) and slug's citext unique index.
-- EXPLAIN expectation: Bitmap Index Scan using idx_subreddits_title_trgm or the slug index; no Seq Scan on subreddits.
SELECT id, slug, title, similarity(slug::text, $1::text) AS sim
FROM subreddits
WHERE slug::text % $1::text
ORDER BY sim DESC, slug::text
LIMIT 10;
