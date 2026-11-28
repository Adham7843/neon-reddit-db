import { readStatements } from '../db.mjs';

const vote = readStatements('vote_post')[0];

export function votePost(pool, userId, postId, value) {
  return pool.query(vote, [userId, postId, value]);
}
