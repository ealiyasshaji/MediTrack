const express = require('express');
const router  = express.Router();
const db      = require('../db');

router.get('/', async (req, res) => {
  try {
    const [statusSummary] = await db.query(`
      SELECT status, COUNT(*) AS total FROM appointments GROUP BY status
    `);

    const [doctorWorkload] = await db.query(`
      SELECT * FROM vw_doctor_workload ORDER BY total_appointments DESC
    `);

    const [monthlyTrend] = await db.query(`
      SELECT DATE_FORMAT(appointment_date, '%Y-%m') AS month,
             COUNT(*) AS total
      FROM appointments
      GROUP BY month ORDER BY month DESC LIMIT 12
    `);

    const [bloodGroups] = await db.query(`
      SELECT blood_group, COUNT(*) AS total FROM patients GROUP BY blood_group ORDER BY total DESC
    `);

    const [specializations] = await db.query(`
      SELECT d.specialization, COUNT(a.appointment_id) AS total
      FROM doctors d
      LEFT JOIN appointments a ON d.doctor_id = a.doctor_id
      GROUP BY d.specialization ORDER BY total DESC
    `);

    const [auditLog] = await db.query(`
      SELECT aa.*, p.name AS patient_name, d.name AS doctor_name
      FROM appointment_audit aa
      JOIN appointments a ON aa.appointment_id = a.appointment_id
      JOIN patients p     ON a.patient_id = p.patient_id
      JOIN doctors  d     ON a.doctor_id  = d.doctor_id
      ORDER BY aa.changed_at DESC LIMIT 20
    `);

    res.render('reports/index', {
      statusSummary, doctorWorkload, monthlyTrend, bloodGroups, specializations, auditLog
    });
  } catch (err) {
    console.error('Reports error:', err);
    res.status(500).send('Error loading reports: ' + err.message);
  }
});

module.exports = router;
