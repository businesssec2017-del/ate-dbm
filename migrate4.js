const fs = require('fs');
const { Client } = require('pg');

(async () => {
  const c = new Client({
    host: 'aws-0-eu-west-1.pooler.supabase.com',
    port: 6543,
    user: 'postgres.qnosbneuvvvqnkglmdoy',
    password: process.env.PGPASSWORD,
    database: 'postgres',
    ssl: { rejectUnauthorized: false },
    connectionTimeoutMillis: 20000,
  });
  await c.connect();
  await c.query(fs.readFileSync(__dirname + '/schema4.sql', 'utf8'));
  const t = await c.query("select table_name from information_schema.tables where table_schema='public' and table_name='project_initiations'");
  console.log('project_initiations:', t.rows.length ? 'created' : 'MISSING');
  await c.end();
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
