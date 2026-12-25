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
  const r = await c.query(
    `select name, total_pct, billed_pct, to_bill_pct from public.projects
     where billed_pct is not null order by name limit 15`
  );
  console.log(JSON.stringify(r.rows, null, 1));
  const n = await c.query('select count(*)::int n, count(billed_pct)::int withk from public.projects');
  console.log(n.rows[0]);
  await c.end();
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
