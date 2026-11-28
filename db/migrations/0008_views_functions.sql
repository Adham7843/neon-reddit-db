CREATE FUNCTION reddit_hot(score INT, created_at TIMESTAMPTZ)
RETURNS DOUBLE PRECISION
LANGUAGE sql IMMUTABLE AS $$
    SELECT sign(score) * log(greatest(abs(score), 1))
         + extract(epoch FROM created_at) / 45000.0
$$;

CREATE FUNCTION posts_before_write()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT'
       OR NEW.score IS DISTINCT FROM OLD.score
       OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
        NEW.hot_score := reddit_hot(NEW.score, NEW.created_at);
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER posts_before_write
BEFORE INSERT OR UPDATE ON posts
FOR EACH ROW EXECUTE FUNCTION posts_before_write();

CREATE FUNCTION refresh_hot_scores()
RETURNS void LANGUAGE sql AS $$
    UPDATE posts SET hot_score = reddit_hot(score, created_at);
$$;

CREATE FUNCTION vote_delta()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF TG_TABLE_NAME = 'post_votes' THEN
        IF TG_OP = 'INSERT' THEN
            UPDATE posts
            SET score = score + NEW.value,
                hot_score = reddit_hot(score + NEW.value, created_at)
            WHERE id = NEW.post_id;
        ELSIF TG_OP = 'UPDATE' THEN
            UPDATE posts
            SET score = score + NEW.value - OLD.value,
                hot_score = reddit_hot(score + NEW.value - OLD.value, created_at)
            WHERE id = NEW.post_id;
        ELSE
            UPDATE posts
            SET score = score - OLD.value,
                hot_score = reddit_hot(score - OLD.value, created_at)
            WHERE id = OLD.post_id;
        END IF;
    ELSE
        IF TG_OP = 'INSERT' THEN
            UPDATE comments SET score = score + NEW.value WHERE id = NEW.comment_id;
        ELSIF TG_OP = 'UPDATE' THEN
            UPDATE comments SET score = score + NEW.value - OLD.value WHERE id = NEW.comment_id;
        ELSE
            UPDATE comments SET score = score - OLD.value WHERE id = OLD.comment_id;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER post_votes_delta
AFTER INSERT OR UPDATE OR DELETE ON post_votes
FOR EACH ROW EXECUTE FUNCTION vote_delta();

CREATE TRIGGER comment_votes_delta
AFTER INSERT OR UPDATE OR DELETE ON comment_votes
FOR EACH ROW EXECUTE FUNCTION vote_delta();

CREATE FUNCTION comment_count_delta()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.deleted_at IS NULL THEN
            UPDATE posts SET comment_count = comment_count + 1 WHERE id = NEW.post_id;
        END IF;
    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.deleted_at IS NULL AND NEW.deleted_at IS NOT NULL THEN
            UPDATE posts SET comment_count = comment_count - 1 WHERE id = NEW.post_id;
        ELSIF OLD.deleted_at IS NOT NULL AND NEW.deleted_at IS NULL THEN
            UPDATE posts SET comment_count = comment_count + 1 WHERE id = NEW.post_id;
        END IF;
    ELSE
        IF OLD.deleted_at IS NULL THEN
            UPDATE posts SET comment_count = comment_count - 1 WHERE id = OLD.post_id;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER comments_count_delta
AFTER INSERT OR UPDATE OR DELETE ON comments
FOR EACH ROW EXECUTE FUNCTION comment_count_delta();

CREATE FUNCTION member_count_delta()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE subreddits SET member_count = member_count + 1 WHERE id = NEW.subreddit_id;
    ELSE
        UPDATE subreddits SET member_count = member_count - 1 WHERE id = OLD.subreddit_id;
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER subreddit_members_count_delta
AFTER INSERT OR DELETE ON subreddit_members
FOR EACH ROW EXECUTE FUNCTION member_count_delta();

CREATE FUNCTION refresh_karma()
RETURNS void LANGUAGE sql AS $$
    UPDATE users AS u
    SET karma =
        COALESCE((SELECT sum(pv.value)::int FROM post_votes pv
                  JOIN posts p ON p.id = pv.post_id
                  WHERE p.author_id = u.id AND p.deleted_at IS NULL), 0)
        + COALESCE((SELECT sum(cv.value)::int FROM comment_votes cv
                    JOIN comments c ON c.id = cv.comment_id
                    WHERE c.author_id = u.id AND c.deleted_at IS NULL), 0);
$$;
