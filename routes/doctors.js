const express = require('express');
const router  = express.Router();
const db      = require('../db');

// LIST — join view with doctors table to get phone
router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT w.*, d.phone, d.email
      FROM vw_doctor_workload w
      JOIN doctors d ON w.doctor_id = d.doctor_id
      ORDER BY w.doctor_name
    `);
    res.render('doctors/index', { doctors: rows });
  } catch (err) {
    console.error('Doctors list error:', err);
    res.status(500).send('Error loading doctors: ' + err.message);
  }
});

router.get('/new', (req, res) => res.render('doctors/form', { doctor: null, error: null }));

router.post('/', async (req, res) => {
  const { name, specialization, phone, email, experience_yrs } = req.body;
  try {
    await db.query(
      `INSERT INTO doctors (name, specialization, phone, email, experience_yrs)
       VALUES (?, ?, ?, ?, ?)`,
      [name, specialization, phone, email, experience_yrs]
    );
    res.redirect('/doctors');
  } catch (err) {
    res.render('doctors/form', { doctor: req.body, error: err.message });
  }
});

router.get('/:id/edit', async (req, res) => {
  try {
    const [[doctor]] = await db.query('SELECT * FROM doctors WHERE doctor_id = ?', [req.params.id]);
    if (!doctor) return res.redirect('/doctors');
    res.render('doctors/form', { doctor, error: null });
  } catch (err) {
    console.error('Doctor edit error:', err);
    res.status(500).send('Error loading doctor: ' + err.message);
  }
});

router.put('/:id', async (req, res) => {
  const { name, specialization, phone, email, experience_yrs } = req.body;
  try {
    await db.query(
      `UPDATE doctors SET name=?, specialization=?, phone=?, email=?, experience_yrs=?
       WHERE doctor_id=?`,
      [name, specialization, phone, email, experience_yrs, req.params.id]
    );
    res.redirect('/doctors');
  } catch (err) {
    res.render('doctors/form', { doctor: { ...req.body, doctor_id: req.params.id }, error: err.message });
  }
});

router.delete('/:id', async (req, res) => {
  try { await db.query('DELETE FROM doctors WHERE doctor_id = ?', [req.params.id]); }
  catch (err) { console.error('Doctor delete error:', err); }
  res.redirect('/doctors');
});

module.exports = router;
