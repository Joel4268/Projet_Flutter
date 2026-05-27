const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'postgres123',
  database: process.env.DB_NAME || 'etudiant_db',
  port: parseInt(process.env.DB_PORT) || 5432,
});

pool.on('error', (err) => {
  console.error('❌ Erreur pool PostgreSQL:', err);
});

module.exports = pool;