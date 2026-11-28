import { loadEnv } from '../src/db.mjs';

loadEnv();
const [action, name] = process.argv.slice(2);

if (!['create', 'delete'].includes(action) || !name) {
  console.error('usage: node scripts/branch.mjs create|delete <name>');
  process.exit(1);
}

const key = process.env.NEON_API_KEY;
const projectId = process.env.NEON_PROJECT_ID;
if (!key || !projectId || projectId.startsWith('replace-with')) {
  console.error('BLOCKED: NEON_API_KEY and a real NEON_PROJECT_ID are required for branch operations. No Neon credentials are available in this workspace.');
  process.exit(1);
}

const base = `https://console.neon.tech/api/v2/projects/${projectId}/branches`;
const headers = { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' };

try {
  if (action === 'create') {
    const response = await fetch(base, { method: 'POST', headers, body: JSON.stringify({ branch: { name } }) });
    const body = await response.json();
    if (!response.ok) throw new Error(JSON.stringify(body));
    console.log(`created branch ${name} (${body.branch?.id ?? 'unknown id'})`);
  } else {
    const list = await fetch(base, { headers });
    const body = await list.json();
    if (!list.ok) throw new Error(JSON.stringify(body));
    const branch = (body.branches ?? []).find((item) => item.name === name);
    if (!branch) throw new Error(`branch ${name} not found`);
    const removed = await fetch(`${base}/${branch.id}`, { method: 'DELETE', headers });
    if (!removed.ok) throw new Error(await removed.text());
    console.log(`deleted branch ${name} (${branch.id})`);
  }
} catch (error) {
  console.error(`BLOCKED: Neon branch ${action} failed: ${error.message}`);
  process.exit(1);
}
