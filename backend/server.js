require('dotenv').config();
const express = require('express');
const cors = require('cors');
const pool = require('./db');

const app = express();
app.use(cors({ origin: '*' }));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

app.get('/', (req, res) => res.send('🚀 API fonctionne'));

// ETUDIANTS
app.get('/etudiants', async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT numet, nom, moyenne,
        CASE WHEN moyenne >= 10 THEN 'admis'
             WHEN moyenne >= 5  THEN 'redoublant'
             ELSE 'exclus' END AS obs
      FROM etudiant ORDER BY numet
    `);
    res.json(result.rows);
  } catch (err) { res.status(500).json({ error: err.message }); }
});

app.get('/etudiants/stats', async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT ROUND(AVG(moyenne)::numeric,2) AS moyenne_classe,
             MIN(moyenne) AS min_moyenne, MAX(moyenne) AS max_moyenne
      FROM etudiant
    `);
    res.json(result.rows[0]);
  } catch (err) { res.status(500).json({ error: err.message }); }
});

app.post('/etudiants', async (req, res) => {
  const { nom, moyenne } = req.body;
  if (!nom || moyenne === undefined)
    return res.status(400).json({ error: 'nom et moyenne requis' });
  try {
    const result = await pool.query(
      'INSERT INTO etudiant (nom, moyenne) VALUES ($1, $2) RETURNING *',
      [nom, parseFloat(moyenne)]
    );
    res.status(201).json(result.rows[0]);
  } catch (err) { res.status(500).json({ error: err.message }); }
});

app.put('/etudiants/:id', async (req, res) => {
  const { nom, moyenne } = req.body;
  try {
    const result = await pool.query(
      'UPDATE etudiant SET nom=$1, moyenne=$2 WHERE numet=$3 RETURNING *',
      [nom, parseFloat(moyenne), parseInt(req.params.id)]
    );
    if (result.rows.length === 0)
      return res.status(404).json({ error: 'Étudiant non trouvé' });
    res.json(result.rows[0]);
  } catch (err) { res.status(500).json({ error: err.message }); }
});

app.delete('/etudiants/:id', async (req, res) => {
  try {
    const result = await pool.query(
      'DELETE FROM etudiant WHERE numet=$1 RETURNING *',
      [parseInt(req.params.id)]
    );
    if (result.rows.length === 0)
      return res.status(404).json({ error: 'Étudiant non trouvé' });
    res.json({ message: 'Supprimé avec succès' });
  } catch (err) { res.status(500).json({ error: err.message }); }
});

// AUTH
app.post('/login', async (req, res) => {
  console.log('📥 LOGIN reçu:', req.body);
  const { username, password } = req.body;
  if (!username || !password)
    return res.status(400).json({ error: 'Champs requis' });
  try {
    const result = await pool.query(
      'SELECT * FROM users WHERE LOWER(username) = LOWER($1)',
      [username.trim()]
    );
    if (result.rows.length === 0)
      return res.status(401).json({ error: 'Utilisateur introuvable' });
    const user = result.rows[0];
    if (user.password !== password.trim())
      return res.status(401).json({ error: 'Mot de passe incorrect' });
    console.log('✅ Connexion OK:', user.username);
    res.json({ success: true, user: user.username });
  } catch (err) {
    console.error('❌ Erreur login:', err.message);
    res.status(500).json({ error: err.message });
  }
});

app.post('/register', async (req, res) => {
  console.log('📥 REGISTER reçu:', req.body);
  const { username, password } = req.body;
  if (!username || !password)
    return res.status(400).json({ error: 'Champs requis' });
  try {
    const exist = await pool.query(
      'SELECT id FROM users WHERE LOWER(username) = LOWER($1)',
      [username.trim()]
    );
    if (exist.rows.length > 0)
      return res.status(409).json({ error: 'Utilisateur existe déjà' });
    const result = await pool.query(
      'INSERT INTO users (username, password) VALUES ($1, $2) RETURNING username',
      [username.trim(), password.trim()]
    );
    console.log('✅ Compte créé:', result.rows[0].username);
    res.status(201).json({ success: true, user: result.rows[0].username });
  } catch (err) {
    console.error('❌ Erreur register:', err.message);
    res.status(500).json({ error: err.message });
  }
});

// BIOMETRIE
app.get('/users/biometric/:username', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT biometric_enabled FROM users WHERE LOWER(username) = LOWER($1)',
      [req.params.username]
    );
    if (result.rows.length === 0)
      return res.status(404).json({ error: 'Utilisateur non trouvé' });
    res.json({ enabled: result.rows[0].biometric_enabled });
  } catch (err) { res.status(500).json({ error: err.message }); }
});

app.post('/users/biometric', async (req, res) => {
  const { username, enabled } = req.body;
  if (!username || enabled === undefined)
    return res.status(400).json({ error: 'username et enabled requis' });
  try {
    const result = await pool.query(
      'UPDATE users SET biometric_enabled=$1 WHERE LOWER(username)=LOWER($2) RETURNING username, biometric_enabled',
      [enabled, username]
    );
    if (result.rows.length === 0)
      return res.status(404).json({ error: 'Utilisateur non trouvé' });
    res.json({ success: true, ...result.rows[0] });
  } catch (err) { res.status(500).json({ error: err.message }); }
});

// LANCEMENT
const PORT = process.env.PORT || 3000;
app.listen(PORT, '0.0.0.0', async () => {
  console.log(`🚀 Serveur démarré sur http://0.0.0.0:${PORT}`);
  try {
    const r = await pool.query('SELECT NOW()');
    console.log('✅ Base de données connectée:', r.rows[0].now);
  } catch (err) {
    console.error('❌ Erreur DB:', err.message);
  }
});

process.on('uncaughtException', (err) => console.error('💥', err.message));
process.on('unhandledRejection', (reason) => console.error('💥', reason));
setInterval(() => console.log('🟢 Serveur actif —', new Date().toLocaleTimeString()), 30000);
