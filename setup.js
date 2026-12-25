const { Client } = require('pg');
const bcrypt = require('bcryptjs');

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

  const hash = bcrypt.hashSync('iniya', 10);
  const r = await c.query("update auth.users set encrypted_password = $1, updated_at = now() where email = 'admin@iniya.com' returning id, email", [hash]);
  console.log('password set:', JSON.stringify(r.rows));

  await c.end();
})().catch(e => { console.error('ERR', e.message); process.exit(1); });
