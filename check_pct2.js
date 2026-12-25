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
    `select count(*)::int n from public.projects p
     where p.billed_pct is null
       and exists(select 1 from public.billing_milestones m where m.project_id = p.id)`
  );
  console.log('with milestones but no billed_pct:', r.rows[0].n);
  const r2 = await c.query(
    `select name, billed_pct, to_bill_pct, total_pct from public.projects
     where billed_pct is null
       and exists(select 1 from public.billing_milestones m where m.project_id = projects.id)
     limit 10`
  );
  console.log(JSON.stringify(r2.rows));
  await c.end();
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
