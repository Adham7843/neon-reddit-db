import fs from 'node:fs';
import path from 'node:path';
import { createPool, parseFlags } from '../src/db.mjs';

const flags = parseFlags(process.argv.slice(2));
const bench = Boolean(flags.bench || flags.posts || flags.comments || flags.votes);
const name = bench ? 'bench.sql' : 'demo.sql';
const file = path.resolve(process.cwd(), 'seed', name);
let sql = fs.readFileSync(file, 'utf8');
const defaults = { posts: 50000, comments: 500000, votes: 2000000 };
for (const key of Object.keys(defaults)) {
  sql = sql.replaceAll(`{{${key}}}`, String(flags[key] ?? defaults[key]));
}

const pool = createPool('direct');
const client = await pool.connect();
try {
  const started = Date.now();
  await client.query(sql);
  const elapsed = Date.now() - started;
  const { rows } = await client.query(`
    SELECT
      (SELECT count(*) FROM users)::int AS users,
      (SELECT count(*) FROM subreddits)::int AS subreddits,
      (SELECT count(*) FROM posts)::int AS posts,
      (SELECT count(*) FROM comments)::int AS comments,
      (SELECT count(*) FROM post_votes)::int AS votes,
      (SELECT count(*) FROM subreddit_members)::int AS members,
      (SELECT count(*) FROM notifications)::int AS notifications
  `);
  console.log(`seeded ${name} in ${elapsed}ms`);
  console.log(JSON.stringify(rows[0]));
} finally {
  client.release();
  await pool.end();
}
