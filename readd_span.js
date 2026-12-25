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

  const exists = await c.query("select id from public.projects where name='IT Park Projects' and client ilike 'Span%'");
  if (!exists.rows.length) {
    const r = await c.query(
      `insert into public.projects (name, client, project_lead, scope, sheet_name, total_pct, billed_pct, to_bill_pct, status, source)
       values ('IT Park Projects','Span Ventures Pvt Ltd','Mr. Karthick Pandian','Active Job Sheet','Active Job Sheet',100,0,100,'Active','ERP job list 02.12.2026') returning id`
    );
    console.log('re-added id', r.rows[0].id);
  } else {
    console.log('already present', exists.rows[0].id);
  }

  const n = await c.query('select count(*)::int n from public.projects');
  console.log('projects now', n.rows[0].n);
  await c.end();
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
