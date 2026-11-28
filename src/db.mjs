import fs from 'node:fs';
import path from 'node:path';
import pg from 'pg';

const { Pool } = pg;

export function loadEnv(file = '.env.local') {
  const target = path.resolve(process.cwd(), file);
  if (!fs.existsSync(target)) return;
  for (const line of fs.readFileSync(target, 'utf8').split(/\r?\n/)) {
    const match = line.match(/^\s*([A-Z][A-Z0-9_]*)\s*=\s*(.*?)\s*$/);
    if (!match || line.trim().startsWith('#')) continue;
    const value = match[2].replace(/^(['"])(.*)\1$/, '$2');
    if (process.env[match[1]] === undefined) process.env[match[1]] = value;
  }
}

export function connectionString(kind = 'pooled') {
  loadEnv();
  const key = kind === 'direct' ? 'DATABASE_URL_UNPOOLED' : 'DATABASE_URL';
  const value = process.env[key];
  if (!value) throw new Error(`${key} is not set`);
  return value;
}

export function createPool(kind = 'pooled') {
  return new Pool({ connectionString: connectionString(kind), max: 10 });
}

export function readStatements(name) {
  const file = path.resolve(process.cwd(), 'queries', `${name}.sql`);
  const sql = fs
    .readFileSync(file, 'utf8')
    .split(/\r?\n/)
    .filter((line) => !line.trim().startsWith('--'))
    .join('\n');
  return sql.split(';').map((part) => part.trim()).filter(Boolean);
}

export function migrationFiles() {
  const dir = path.resolve(process.cwd(), 'db', 'migrations');
  return fs.readdirSync(dir).filter((name) => name.endsWith('.sql')).sort().map((name) => path.join(dir, name));
}

export async function applySqlFile(client, file) {
  return client.query(fs.readFileSync(file, 'utf8'));
}

export function assert(condition, message) {
  if (!condition) throw new Error(message);
  console.log(`PASS ${message}`);
}

export function parseFlags(args) {
  const flags = {};
  for (const arg of args) {
    const match = arg.match(/^--([a-z][a-z0-9-]*)(?:=(.*))?$/);
    if (!match) continue;
    flags[match[1]] = match[2] === undefined ? true : match[2];
  }
  return flags;
}
