import { createPool } from '../src/db.mjs';

const pool = createPool('direct');
const client = await pool.connect();
try {
  await client.query('SELECT refresh_hot_scores()');
  console.log('PASS refresh_hot_scores()');
  await client.query('SELECT refresh_karma()');
  console.log('PASS refresh_karma()');
} finally {
  client.release();
  await pool.end();
}
