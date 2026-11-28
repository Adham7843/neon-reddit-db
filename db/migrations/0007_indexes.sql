CREATE INDEX idx_posts_sub_new ON posts (subreddit_id, created_at DESC, id DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_posts_sub_top ON posts (subreddit_id, score DESC, id DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_posts_sub_hot ON posts (subreddit_id, hot_score DESC, id DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_posts_home_hot ON posts (hot_score DESC, id DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_posts_search ON posts USING GIN (search_vec);
CREATE INDEX idx_posts_title_trgm ON posts USING GIN (title gin_trgm_ops);
CREATE INDEX idx_posts_author ON posts (author_id, created_at DESC);

CREATE INDEX idx_comments_path ON comments USING GIST (path);
CREATE INDEX idx_comments_post_score ON comments (post_id, score DESC, created_at ASC) WHERE deleted_at IS NULL;
CREATE INDEX idx_comments_parent ON comments (parent_id, created_at ASC);
CREATE INDEX idx_comments_author ON comments (author_id, created_at DESC);

CREATE INDEX idx_subreddits_title_trgm ON subreddits USING GIN (title gin_trgm_ops);
CREATE INDEX idx_subreddit_members_user ON subreddit_members (user_id, subreddit_id);
CREATE INDEX idx_post_votes_post ON post_votes (post_id);
CREATE INDEX idx_post_votes_user_created ON post_votes (user_id, created_at DESC);
CREATE INDEX idx_comment_votes_comment ON comment_votes (comment_id);
CREATE INDEX idx_comment_votes_user_created ON comment_votes (user_id, created_at DESC);
CREATE INDEX idx_notifications_inbox ON notifications (recipient_id, created_at DESC) WHERE is_read = false;
CREATE INDEX idx_reports_queue ON reports (subreddit_id, status, created_at DESC);
CREATE INDEX idx_mod_actions_sub ON mod_actions (subreddit_id, created_at DESC);
