import { readStatements } from '../db.mjs';

const [tree, topReplies] = readStatements('comment_tree');

export function getCommentTree(pool, postId, ancestorPath) {
  return pool.query(tree, [postId, ancestorPath]);
}

export function getTopReplies(pool, postId) {
  return pool.query(topReplies, [postId]);
}
