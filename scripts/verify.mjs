import { createPool, readStatements } from '../src/db.mjs';

const pool = createPool('direct');
const client = await pool.connect();
const UUID_MAX = 'ffffffff-ffff-ffff-ffff-ffffffffffff';
let failures = 0;

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

async function check(name, fn) {
  await client.query('SAVEPOINT verify_check');
  try {
    await fn();
    await client.query('RELEASE SAVEPOINT verify_check');
    console.log(`PASS ${name}`);
  } catch (error) {
    await client.query('ROLLBACK TO SAVEPOINT verify_check');
    await client.query('RELEASE SAVEPOINT verify_check');
    failures += 1;
    console.log(`FAIL ${name}: ${error.message}`);
  }
}

try {
  await client.query('BEGIN');
  const subreddit = (await client.query('SELECT id FROM subreddits ORDER BY id LIMIT 1')).rows[0];
  const user = (await client.query('SELECT id FROM users ORDER BY id LIMIT 1')).rows[0];
  assert(subreddit && user, 'demo seed provides a subreddit and a user');

  await check('a user cannot double-vote (composite PK)', async () => {
    const post = (await client.query('SELECT id FROM posts ORDER BY id LIMIT 1')).rows[0];
    await client.query('SAVEPOINT double_vote');
    let rejected = false;
    try {
      await client.query('INSERT INTO post_votes (user_id, post_id, value) VALUES ($1, $2, 1) ON CONFLICT DO NOTHING', [user.id, post.id]);
      await client.query('INSERT INTO post_votes (user_id, post_id, value) VALUES ($1, $2, 1)', [user.id, post.id]);
    } catch (error) {
      rejected = error.code === '23505';
      await client.query('ROLLBACK TO SAVEPOINT double_vote');
    }
    await client.query('RELEASE SAVEPOINT double_vote');
    assert(rejected, 'a duplicate vote is rejected with a unique violation');
  });

  await check('upvote then downvote yields score -1 (delta -2 on flip)', async () => {
    const newUser = (await client.query("INSERT INTO users (username, email) VALUES ('verify_voter', 'verify_voter@example.com') RETURNING id")).rows[0];
    const newPost = (await client.query('INSERT INTO posts (subreddit_id, author_id, title) VALUES ($1, $2, $3) RETURNING id', [subreddit.id, newUser.id, 'verify vote flip'])).rows[0];
    await client.query('INSERT INTO post_votes (user_id, post_id, value) VALUES ($1, $2, 1)', [newUser.id, newPost.id]);
    await client.query('UPDATE post_votes SET value = -1 WHERE user_id = $1 AND post_id = $2', [newUser.id, newPost.id]);
    const score = (await client.query('SELECT score FROM posts WHERE id = $1', [newPost.id])).rows[0].score;
    assert(score === -1, `flip score is -1 (got ${score})`);
  });

  await check('posts.comment_count equals visible comment count', async () => {
    const { rows } = await client.query(`
      SELECT p.id, p.comment_count,
             (SELECT count(*)::int FROM comments c WHERE c.post_id = p.id AND c.deleted_at IS NULL) AS actual
      FROM posts p
    `);
    const bad = rows.filter((row) => row.comment_count !== row.actual);
    assert(bad.length === 0, `${rows.length} posts have correct comment_count`);
  });

  await check('hot feed ordering is strictly descending by (hot_score, id)', async () => {
    const sql = readStatements('feed_hot')[0];
    const { rows } = await client.query(sql, [subreddit.id, '1e100', UUID_MAX, 1000]);
    assert(rows.length > 1, 'hot feed returns more than one row');
    let ordered = true;
    for (let i = 1; i < rows.length; i += 1) {
      const previous = rows[i - 1];
      const current = rows[i];
      if (previous.hot_score < current.hot_score || (previous.hot_score === current.hot_score && previous.id < current.id)) ordered = false;
    }
    assert(ordered, `${rows.length} hot feed rows are ordered`);
  });

  await check('ltree subtree returns exactly the descendants of a root', async () => {
    const root = (await client.query('SELECT id, path, post_id FROM comments WHERE parent_id IS NULL ORDER BY id LIMIT 1')).rows[0];
    assert(root, 'demo seed provides a root comment');
    const tree = readStatements('comment_tree')[0];
    const actual = (await client.query(tree, [root.post_id, root.path])).rows.map((row) => String(row.id)).sort();
    const expected = (await client.query(`
      WITH RECURSIVE descendants AS (
        SELECT id FROM comments WHERE id = $1::bigint AND deleted_at IS NULL
        UNION ALL
        SELECT c.id FROM comments c JOIN descendants d ON c.parent_id = d.id WHERE c.deleted_at IS NULL
      )
      SELECT id FROM descendants
    `, [root.id])).rows.map((row) => String(row.id)).sort();
    assert(JSON.stringify(actual) === JSON.stringify(expected), `${expected.length} subtree comments match the recursive walk`);
  });

  await check('keyset pagination has no duplicates and no gaps', async () => {
    const sql = readStatements('feed_new')[0];
    const expected = (await client.query('SELECT id FROM posts WHERE subreddit_id = $1 AND deleted_at IS NULL ORDER BY created_at DESC, id DESC', [subreddit.id])).rows.map((row) => String(row.id));
    const collected = [];
    let sortKey = 'infinity';
    let id = UUID_MAX;
    for (let page = 0; page < 1000; page += 1) {
      const { rows } = await client.query(sql, [subreddit.id, sortKey, id, 7]);
      if (rows.length === 0) break;
      collected.push(...rows.map((row) => String(row.id)));
      const last = rows[rows.length - 1];
      sortKey = last.created_at;
      id = last.id;
    }
    assert(JSON.stringify(collected) === JSON.stringify(expected), `${expected.length} posts paginated without duplicates or gaps`);
  });

  await check('full-text search returns the seeded target post', async () => {
    const target = (await client.query("SELECT id FROM posts WHERE title ILIKE '%planner%' AND deleted_at IS NULL ORDER BY id LIMIT 1")).rows[0];
    assert(target, 'demo seed contains a planner post');
    const sql = readStatements('search_posts')[0];
    const { rows } = await client.query(sql, ['planner', 25]);
    assert(rows.some((row) => String(row.id) === String(target.id)), 'search returns the planner post');
  });

  await check('member_count matches actual memberships', async () => {
    const { rows } = await client.query(`
      SELECT s.id, s.member_count,
             (SELECT count(*)::int FROM subreddit_members m WHERE m.subreddit_id = s.id) AS actual
      FROM subreddits s
    `);
    const bad = rows.filter((row) => row.member_count !== row.actual);
    assert(bad.length === 0, `${rows.length} subreddits have correct member_count`);
  });

  await client.query('ROLLBACK');
  console.log(`db:verify ${failures === 0 ? 'PASS' : 'FAIL'}: ${8 - failures} passed, ${failures} failed`);
} catch (error) {
  await client.query('ROLLBACK');
  console.error(`db:verify BLOCKED: ${error.message}`);
  failures += 1;
} finally {
  client.release();
  await pool.end();
}

if (failures > 0) process.exitCode = 1;
