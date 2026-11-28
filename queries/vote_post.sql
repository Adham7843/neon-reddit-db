-- Access path: post_votes_pkey for the upsert; vote_delta AFTER trigger adjusts posts.score and hot_score.
-- EXPLAIN expectation: Insert on post_votes with Index Scan using post_votes_pkey.
INSERT INTO post_votes (user_id, post_id, value)
VALUES ($1::bigint, $2::uuid, $3::smallint)
ON CONFLICT (user_id, post_id) DO UPDATE
SET value = EXCLUDED.value, created_at = now()
RETURNING value, created_at;
