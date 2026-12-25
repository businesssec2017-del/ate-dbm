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
    connectionTimeoutMillis: 15000,
  });
  await c.connect();
  await c.query(fs.readFileSync(__dirname + '/schema.sql', 'utf8'));
  const t = await c.query("select table_name from information_schema.tables where table_schema='public' order by 1");
  console.log('tables:', t.rows.map(r => r.table_name).join(', '));
  const p = await c.query("select tablename, count(*) from pg_policies where schemaname='public' group by 1 order by 1");
  console.log('policies:', JSON.stringify(p.rows));
  await c.end();
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
