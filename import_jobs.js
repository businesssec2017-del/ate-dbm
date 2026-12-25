const fs = require('fs');
const { Client } = require('pg');

const data = JSON.parse(fs.readFileSync(__dirname + '/jobs.json', 'utf8'));

function norm(s) {
  return String(s || '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
}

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
  await c.query(fs.readFileSync(__dirname + '/schema2.sql', 'utf8'));

  // index existing projects by normalised name
  const existing = await c.query('select id, name from public.projects');
  const byName = new Map(existing.rows.map(r => [norm(r.name), r.id]));

  // overall gives code + status; active gives billing
  const overallByJob = new Map();
  for (const o of data.overall) {
    const k = norm(o.job);
    if (!overallByJob.has(k)) overallByJob.set(k, o);
  }

  let created = 0, updated = 0, msInserted = 0, msSkipped = 0;
  const seen = new Set();

  for (const a of data.active) {
    const k = norm(a.job);
    const o = overallByJob.get(k) || {};
    const status = o.status && /hold/i.test(o.status) ? 'On Hold'
      : (o.status && /leave it/i.test(o.status) ? 'Planning' : 'Active');

    const row = {
      name: a.job,
      client: a.client || o.client || null,
      project_lead: a.lead || o.lead || null,
      scope: a.sheet || o.sheet || null,
      project_code: o.code || null,
      sheet_name: a.sheet || null,
      order_date: a.order_date || null,
      last_bill_date: a.last_bill || null,
      total_pct: a.total_pct,
      billed_pct: a.billed_pct,
      to_bill_pct: a.to_bill_pct,
      status,
      source: 'ERP job list 02.12.2026',
    };

    let id = byName.get(k);
    if (id) {
      await c.query(
        `update public.projects set client=coalesce($2,client), project_lead=coalesce($3,project_lead),
           scope=coalesce($4,scope), project_code=coalesce($5,project_code), sheet_name=coalesce($6,sheet_name),
           order_date=coalesce($7,order_date), last_bill_date=coalesce($8,last_bill_date),
           total_pct=$9, billed_pct=$10, to_bill_pct=$11, status=$12, source=$13
         where id=$1`,
        [id, row.client, row.project_lead, row.scope, row.project_code, row.sheet_name,
         row.order_date, row.last_bill_date, row.total_pct, row.billed_pct, row.to_bill_pct, row.status, row.source]
      );
      updated++;
    } else {
      const r = await c.query(
        `insert into public.projects (name, client, project_lead, scope, project_code, sheet_name,
           order_date, last_bill_date, total_pct, billed_pct, to_bill_pct, status, source)
         values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13) returning id`,
        [row.name, row.client, row.project_lead, row.scope, row.project_code, row.sheet_name,
         row.order_date, row.last_bill_date, row.total_pct, row.billed_pct, row.to_bill_pct, row.status, row.source]
      );
      id = r.rows[0].id;
      byName.set(k, id);
      created++;
    }
    seen.add(k);

    // milestones: replace for this project
    await c.query('delete from public.billing_milestones where project_id=$1', [id]);
    let seq = 0;
    for (const m of a.milestones) {
      seq++;
      await c.query(
        'insert into public.billing_milestones (project_id, seq, pct, description, status) values ($1,$2,$3,$4,$5)',
        [id, seq, m.pct, m.desc || null, m.status]
      );
      msInserted++;
    }
    if (!a.milestones.length) msSkipped++;
  }

  // projects that appear only in Overall (no billing sheet) -> still add, status from Overall
  let extra = 0;
  for (const o of data.overall) {
    const k = norm(o.job);
    if (seen.has(k)) continue;
    if (byName.has(k)) continue;
    const status = o.status && /hold/i.test(o.status) ? 'On Hold'
      : (o.status && /leave it/i.test(o.status) ? 'Planning' : 'Active');
    const r = await c.query(
      `insert into public.projects (name, client, project_lead, scope, project_code, status, source)
       values ($1,$2,$3,$4,$5,$6,$7) returning id`,
      [o.job, o.client || null, o.lead || null, o.sheet || null, o.code || null, status, 'ERP job list 02.12.2026']
    );
    byName.set(k, r.rows[0].id);
    seen.add(k);
    extra++;
  }

  const tot = await c.query('select count(*)::int n from public.projects');
  const mst = await c.query('select count(*)::int n from public.billing_milestones');
  const st = await c.query("select status, count(*)::int n from public.billing_milestones group by 1 order by 2 desc");
  console.log({ created, updated, extra, msInserted, msSkipped, projects: tot.rows[0].n, milestones: mst.rows[0].n });
  console.log('milestone status:', JSON.stringify(st.rows));
  await c.end();
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
