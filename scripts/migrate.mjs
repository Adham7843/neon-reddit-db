import path from 'node:path';
import { createPool, migrationFiles, applySqlFile, parseFlags } from '../src/db.mjs';

const flags = parseFlags(process.argv.slice(2));
const pool = createPool('direct');
const client = await pool.connect();

try {
  await client.query('CREATE TABLE IF NOT EXISTS schema_migrations (filename TEXT PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT now())');
  const { rows } = await client.query('SELECT filename, applied_at FROM schema_migrations ORDER BY filename');
  const applied = new Map(rows.map((row) => [row.filename, row.applied_at]));
  const files = migrationFiles();

  if (flags.status) {
    for (const file of files) {
      const name = path.basename(file);
      console.log(`${applied.has(name) ? 'applied' : 'pending'} ${name}`);
    }
  } else {
    await client.query('BEGIN');
    try {
      for (const file of files) {
        const name = path.basename(file);
        if (applied.has(name)) continue;
        await applySqlFile(client, file);
        await client.query('INSERT INTO schema_migrations (filename) VALUES ($1)', [name]);
        console.log(`applied ${name}`);
      }
      await client.query('COMMIT');
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    }
    console.log(`migrations complete: ${files.length - applied.size} applied, ${applied.size} already present`);
  }
} finally {
  client.release();
  await pool.end();
}
