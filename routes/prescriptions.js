const express = require('express');
const router  = express.Router();
const db      = require('../db');

// LIST
router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT pr.*, p.name AS patient_name, d.name AS doctor_name,
             a.appointment_date, a.reason
      FROM prescriptions pr
      JOIN appointments a ON pr.appointment_id = a.appointment_id
      JOIN patients p     ON a.patient_id = p.patient_id
      JOIN doctors d      ON a.doctor_id  = d.doctor_id
      ORDER BY pr.issued_at DESC
    `);
    res.render('prescriptions/index', { prescriptions: rows });
  } catch (err) {
    console.error('Prescriptions list error:', err);
    res.status(500).send('Error loading prescriptions: ' + err.message);
  }
});

// NEW FORM
router.get('/new', async (req, res) => {
  try {
    const [appointments] = await db.query(`
      SELECT a.appointment_id, p.name AS patient_name, d.name AS doctor_name,
             a.appointment_date, a.reason
      FROM appointments a
      JOIN patients p ON a.patient_id = p.patient_id
      JOIN doctors  d ON a.doctor_id  = d.doctor_id
      WHERE a.status = 'Scheduled'
        AND a.appointment_id NOT IN (SELECT appointment_id FROM prescriptions)
      ORDER BY a.appointment_date
    `);
    res.render('prescriptions/form', { prescription: null, appointments, error: null });
  } catch (err) {
    console.error('Prescription new form error:', err);
    res.status(500).send('Error loading form: ' + err.message);
  }
});

// CREATE
router.post('/', async (req, res) => {
  const { appointment_id, diagnosis, medicine, dosage, notes } = req.body;
  try {
    await db.query(
      `INSERT INTO prescriptions (appointment_id, diagnosis, medicine, dosage, notes)
       VALUES (?, ?, ?, ?, ?)`,
      [appointment_id, diagnosis, medicine, dosage, notes || null]
    );
    res.redirect('/prescriptions');
  } catch (err) {
    try {
      const [appointments] = await db.query(`
        SELECT a.appointment_id, p.name AS patient_name, d.name AS doctor_name,
               a.appointment_date, a.reason
        FROM appointments a
        JOIN patients p ON a.patient_id = p.patient_id
        JOIN doctors  d ON a.doctor_id  = d.doctor_id
        WHERE a.status = 'Scheduled'
          AND a.appointment_id NOT IN (SELECT appointment_id FROM prescriptions)
        ORDER BY a.appointment_date
      `);
      res.render('prescriptions/form', { prescription: req.body, appointments, error: err.message });
    } catch (e) {
      res.status(500).send('Error: ' + err.message);
    }
  }
});

// EDIT FORM
router.get('/:id/edit', async (req, res) => {
  try {
    const [[pr]] = await db.query(`
      SELECT pr.*, p.name AS patient_name, d.name AS doctor_name, a.appointment_date
      FROM prescriptions pr
      JOIN appointments a ON pr.appointment_id = a.appointment_id
      JOIN patients p     ON a.patient_id = p.patient_id
      JOIN doctors d      ON a.doctor_id  = d.doctor_id
      WHERE pr.prescription_id = ?
    `, [req.params.id]);
    if (!pr) return res.redirect('/prescriptions');
    res.render('prescriptions/edit', { prescription: pr, error: null });
  } catch (err) {
    console.error('Prescription edit error:', err);
    res.status(500).send('Error loading prescription: ' + err.message);
  }
});

// UPDATE
router.put('/:id', async (req, res) => {
  const { diagnosis, medicine, dosage, notes } = req.body;
  try {
    await db.query(
      `UPDATE prescriptions SET diagnosis=?, medicine=?, dosage=?, notes=?
       WHERE prescription_id=?`,
      [diagnosis, medicine, dosage, notes || null, req.params.id]
    );
    res.redirect('/prescriptions');
  } catch (err) {
    res.render('prescriptions/edit', { prescription: { ...req.body, prescription_id: req.params.id }, error: err.message });
  }
});

// DELETE
router.delete('/:id', async (req, res) => {
  try { await db.query('DELETE FROM prescriptions WHERE prescription_id = ?', [req.params.id]); }
  catch (err) { console.error('Prescription delete error:', err); }
  res.redirect('/prescriptions');
});

module.exports = router;
