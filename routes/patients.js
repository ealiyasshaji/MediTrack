const express = require('express');
const router  = express.Router();
const db      = require('../db');

// LIST
router.get('/', async (req, res) => {
  try {
    const search = req.query.search || '';
    const [rows] = await db.query(
      `SELECT * FROM patients WHERE name LIKE ? OR phone LIKE ? ORDER BY name`,
      [`%${search}%`, `%${search}%`]
    );
    res.render('patients/index', { patients: rows, search });
  } catch (err) {
    console.error('Patients list error:', err);
    res.status(500).send('Error loading patients: ' + err.message);
  }
});

// NEW FORM
router.get('/new', (req, res) => res.render('patients/form', { patient: null, error: null }));

// CREATE
router.post('/', async (req, res) => {
  const { name, dob, gender, blood_group, phone, email, address } = req.body;
  try {
    await db.query(
      `INSERT INTO patients (name, dob, gender, blood_group, phone, email, address)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [name, dob, gender, blood_group, phone, email || null, address || null]
    );
    res.redirect('/patients');
  } catch (err) {
    res.render('patients/form', { patient: req.body, error: err.message });
  }
});

// EDIT FORM
router.get('/:id/edit', async (req, res) => {
  try {
    const [[patient]] = await db.query('SELECT * FROM patients WHERE patient_id = ?', [req.params.id]);
    if (!patient) return res.redirect('/patients');
    res.render('patients/form', { patient, error: null });
  } catch (err) {
    console.error('Patient edit error:', err);
    res.status(500).send('Error loading patient: ' + err.message);
  }
});

// UPDATE
router.put('/:id', async (req, res) => {
  const { name, dob, gender, blood_group, phone, email, address } = req.body;
  try {
    await db.query(
      `UPDATE patients SET name=?, dob=?, gender=?, blood_group=?, phone=?, email=?, address=?
       WHERE patient_id=?`,
      [name, dob, gender, blood_group, phone, email || null, address || null, req.params.id]
    );
    res.redirect('/patients');
  } catch (err) {
    const patient = { ...req.body, patient_id: req.params.id };
    res.render('patients/form', { patient, error: err.message });
  }
});

// DELETE
router.delete('/:id', async (req, res) => {
  try {
    await db.query('DELETE FROM patients WHERE patient_id = ?', [req.params.id]);
  } catch (err) {
    console.error('Patient delete error:', err);
    // trigger will block if scheduled appointments exist
  }
  res.redirect('/patients');
});

// VIEW HISTORY
router.get('/:id/history', async (req, res) => {
  try {
    const [[patient]] = await db.query('SELECT * FROM patients WHERE patient_id = ?', [req.params.id]);
    if (!patient) return res.redirect('/patients');
    const [history] = await db.query(
      `SELECT * FROM vw_patient_history WHERE patient_id = ? ORDER BY appointment_date DESC`,
      [req.params.id]
    );
    res.render('patients/history', { patient, history });
  } catch (err) {
    console.error('Patient history error:', err);
    res.status(500).send('Error loading history: ' + err.message);
  }
});

module.exports = router;
