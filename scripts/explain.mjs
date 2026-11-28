import { createPool, readStatements } from '../src/db.mjs';

const UUID_MAX = 'ffffffff-ffff-ffff-ffff-ffffffffffff';
const pool = createPool('pooled');
const client = await pool.connect();
let warnings = 0;

try {
  const subreddit = (await client.query('SELECT id FROM subreddits ORDER BY id LIMIT 1')).rows[0];
  const user = (await client.query('SELECT id FROM users ORDER BY id LIMIT 1')).rows[0];
  const post = (await client.query('SELECT id FROM posts ORDER BY id LIMIT 1')).rows[0];
  const root = (await client.query('SELECT path FROM comments WHERE parent_id IS NULL ORDER BY id LIMIT 1')).rows[0];
  if (!subreddit || !user || !post || !root) throw new Error('demo seed is missing; run npm run db:seed first');

  const plans = [
    ['feed_new', readStatements('feed_new')[0], [subreddit.id, 'infinity', UUID_MAX, 25]],
    ['feed_top', readStatements('feed_top')[0], [subreddit.id, '2147483647', UUID_MAX, 25]],
    ['feed_hot', readStatements('feed_hot')[0], [subreddit.id, '1e100', UUID_MAX, 25]],
    ['feed_home', readStatements('feed_home')[0], [user.id, '1e100', UUID_MAX, 25]],
    ['comment_tree', readStatements('comment_tree')[0], [post.id, root.path]],
    ['search_posts', readStatements('search_posts')[0], ['planner', 25]],
  ];

  for (const [name, sql, values] of plans) {
    const { rows } = await client.query(`EXPLAIN (ANALYZE, BUFFERS) ${sql}`, values);
    const text = rows.map((row) => row['QUERY PLAN']).join('\n');
    console.log(`--- ${name} ---`);
    console.log(text);
    if (['feed_new', 'feed_top', 'feed_hot', 'feed_home'].includes(name) && /Seq Scan on posts\b/.test(text)) {
      warnings += 1;
      console.log(`WARN ${name}: Seq Scan on posts (soft check with a small seed; run db:seed:bench for realistic plans)`);
    }
  }

  console.log(`db:explain PASS: ${plans.length} plans printed, ${warnings} soft Seq Scan warnings`);
} catch (error) {
  console.error(`db:explain FAIL: ${error.message}`);
  process.exitCode = 1;
} finally {
  client.release();
  await pool.end();
}
