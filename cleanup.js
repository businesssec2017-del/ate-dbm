const { Client } = require('pg');

(async () => {
  const c = new Client({
    host: 'aws-0-eu-west-1.pooler.supabase.com',
    port: 6543,
    user: 'postgres.qnosbneuvvvqnkglmdoy',
    password: process.env.PGPASSWORD,
    database: 'postgres',
    ssl: { rejectUnauthorized: false },
  });
  await c.connect();

  const bad = await c.query(
    "select id, name from public.projects where name like '=%' or name ilike 'Total%' or name ilike 'Grand%' or name ilike '%Projects' order by name"
  );
  console.log('to delete:', JSON.stringify(bad.rows, null, 1));

  const d = await c.query(
    "delete from public.projects where name like '=%' or name ilike 'Total%' or name ilike 'Grand%' or name ilike '%Projects' returning id"
  );
  console.log('deleted', d.rowCount);

  const n = await c.query('select count(*)::int n from public.projects');
  const m = await c.query('select count(*)::int n from public.billing_milestones');
  console.log('projects now', n.rows[0].n, 'milestones', m.rows[0].n);
  await c.end();
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
