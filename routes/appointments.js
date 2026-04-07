const express = require('express');
const router  = express.Router();
const db      = require('../db');

// LIST
router.get('/', async (req, res) => {
  try {
    const status = req.query.status || '';
    let query = 'SELECT * FROM vw_appointment_details';
    const params = [];
    if (status) { query += ' WHERE status = ?'; params.push(status); }
    query += ' ORDER BY appointment_date DESC';
    const [rows] = await db.query(query, params);
    res.render('appointments/index', { appointments: rows, status });
  } catch (err) {
    console.error('Appointments list error:', err);
    res.status(500).send('Error loading appointments: ' + err.message);
  }
});

// NEW FORM
router.get('/new', async (req, res) => {
  try {
    const [patients] = await db.query('SELECT patient_id, name FROM patients ORDER BY name');
    const [doctors]  = await db.query('SELECT doctor_id, name, specialization FROM doctors ORDER BY name');
    res.render('appointments/form', { appointment: null, patients, doctors, error: null });
  } catch (err) {
    console.error('Appointment new form error:', err);
    res.status(500).send('Error loading form: ' + err.message);
  }
});

// CREATE
router.post('/', async (req, res) => {
  const { patient_id, doctor_id, appointment_date, reason } = req.body;
  try {
    await db.query(
      `INSERT INTO appointments (patient_id, doctor_id, appointment_date, reason)
       VALUES (?, ?, ?, ?)`,
      [patient_id, doctor_id, appointment_date, reason || null]
    );
    res.redirect('/appointments');
  } catch (err) {
    try {
      const [patients] = await db.query('SELECT patient_id, name FROM patients ORDER BY name');
      const [doctors]  = await db.query('SELECT doctor_id, name, specialization FROM doctors ORDER BY name');
      res.render('appointments/form', { appointment: req.body, patients, doctors, error: err.message });
    } catch (e) {
      res.status(500).send('Error: ' + err.message);
    }
  }
});

// EDIT FORM
router.get('/:id/edit', async (req, res) => {
  try {
    const [[appt]]   = await db.query('SELECT * FROM appointments WHERE appointment_id = ?', [req.params.id]);
    if (!appt) return res.redirect('/appointments');
    const [patients] = await db.query('SELECT patient_id, name FROM patients ORDER BY name');
    const [doctors]  = await db.query('SELECT doctor_id, name, specialization FROM doctors ORDER BY name');
    res.render('appointments/form', { appointment: appt, patients, doctors, error: null });
  } catch (err) {
    console.error('Appointment edit error:', err);
    res.status(500).send('Error loading appointment: ' + err.message);
  }
});

// UPDATE
router.put('/:id', async (req, res) => {
  const { patient_id, doctor_id, appointment_date, reason, status } = req.body;
  try {
    await db.query(
      `UPDATE appointments SET patient_id=?, doctor_id=?, appointment_date=?, reason=?, status=?
       WHERE appointment_id=?`,
      [patient_id, doctor_id, appointment_date, reason || null, status, req.params.id]
    );
    res.redirect('/appointments');
  } catch (err) {
    try {
      const [patients] = await db.query('SELECT patient_id, name FROM patients ORDER BY name');
      const [doctors]  = await db.query('SELECT doctor_id, name, specialization FROM doctors ORDER BY name');
      res.render('appointments/form', {
        appointment: { ...req.body, appointment_id: req.params.id },
        patients, doctors, error: err.message
      });
    } catch (e) {
      res.status(500).send('Error: ' + err.message);
    }
  }
});

// DELETE
router.delete('/:id', async (req, res) => {
  try { await db.query('DELETE FROM appointments WHERE appointment_id = ?', [req.params.id]); }
  catch (err) { console.error('Appointment delete error:', err); }
  res.redirect('/appointments');
});

module.exports = router;
