import { readStatements } from '../db.mjs';

const feeds = {
  new: readStatements('feed_new')[0],
  top: readStatements('feed_top')[0],
  hot: readStatements('feed_hot')[0],
  home: readStatements('feed_home')[0],
};

const detail = readStatements('post_detail')[0];

export function getFeed(pool, kind, subredditId, cursor, limit = 25) {
  const statement = feeds[kind];
  if (!statement) throw new Error(`unknown feed: ${kind}`);
  if (kind === 'home') {
    return pool.query(statement, [subredditId, cursor.score, cursor.id, limit]);
  }
  return pool.query(statement, [subredditId, cursor.sortKey, cursor.id, limit]);
}

export function getPostDetail(pool, postId, userId) {
  return pool.query(detail, [postId, userId]);
}
