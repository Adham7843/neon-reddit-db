import { readStatements } from '../db.mjs';

const search = readStatements('search_posts')[0];
const autocomplete = readStatements('autocomplete_subreddits')[0];

export function searchPosts(pool, term, limit = 25) {
  return pool.query(search, [term, limit]);
}

export function autocompleteSubreddits(pool, prefix) {
  return pool.query(autocomplete, [prefix]);
}
