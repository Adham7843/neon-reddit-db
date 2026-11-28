import { execFileSync } from 'node:child_process';
import { createPool, connectionString, parseFlags } from '../src/db.mjs';

const flags = parseFlags(process.argv.slice(2));
const url = connectionString('direct');
const host = new URL(url).hostname.toLowerCase();
const branch = process.env.NEON_BRANCH || 'main';

if (host.endsWith('.neon.tech') && branch === 'main' && !flags.force) {
  console.error(`BLOCKED: refusing to reset Neon main branch (${host}). Pass --force to override.`);
  process.exit(1);
}

const pool = createPool('direct');
const client = await pool.connect();
try {
  await client.query('DROP SCHEMA public CASCADE');
  await client.query('CREATE SCHEMA public');
  console.log('schema recreated');
} finally {
  client.release();
  await pool.end();
}

execFileSync(process.execPath, ['scripts/migrate.mjs'], { stdio: 'inherit', cwd: process.cwd() });
execFileSync(process.execPath, ['scripts/seed.mjs'], { stdio: 'inherit', cwd: process.cwd() });
