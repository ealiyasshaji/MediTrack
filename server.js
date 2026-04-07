const express      = require('express');
const bodyParser   = require('body-parser');
const methodOverride = require('method-override');
const session      = require('express-session');
const path         = require('path');
const db           = require('./db');

const app  = express();
const PORT = 3000;

app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));

app.use(bodyParser.urlencoded({ extended: true }));
app.use(bodyParser.json());
app.use(methodOverride('_method'));
app.use(express.static(path.join(__dirname, 'public')));

app.use(session({
  secret: 'meditrack_secret_2024',
  resave: false,
  saveUninitialized: false,
  cookie: { maxAge: 1000 * 60 * 60 * 8 } // 8 hours
}));

// ── Auth middleware ──────────────────────────────────
function requireAuth(roles) {
  return (req, res, next) => {
    if (!req.session.user) return res.redirect('/auth/login');
    if (roles && !roles.includes(req.session.user.role)) {
      return res.status(403).render('auth/forbidden', { user: req.session.user });
    }
    next();
  };
}

// Make user available in all views
app.use((req, res, next) => {
  res.locals.user = req.session.user || null;
  next();
});

// ── Routes ───────────────────────────────────────────
app.use('/auth', require('./routes/auth'));

app.use('/patients',      requireAuth(['admin', 'doctor']),  require('./routes/patients'));
app.use('/doctors',       requireAuth(['admin']),             require('./routes/doctors'));
app.use('/appointments',  requireAuth(['admin', 'doctor', 'patient']), require('./routes/appointments'));
app.use('/prescriptions', requireAuth(['admin', 'doctor']),  require('./routes/prescriptions'));
app.use('/reports',       requireAuth(['admin']),             require('./routes/reports'));

// ── Dashboard ────────────────────────────────────────
app.get('/', requireAuth(), async (req, res) => {
  try {
    const role = req.session.user.role;

    const [[{ patients }]]      = await db.query('SELECT COUNT(*) AS patients FROM patients');
    const [[{ doctors }]]       = await db.query('SELECT COUNT(*) AS doctors FROM doctors');
    const [[{ appointments }]]  = await db.query('SELECT COUNT(*) AS appointments FROM appointments');
    const [[{ prescriptions }]] = await db.query('SELECT COUNT(*) AS prescriptions FROM prescriptions');

    let recent = [];
    if (role === 'patient') {
      const pid = req.session.user.ref_id;
      [recent] = await db.query(`
        SELECT a.appointment_id, p.name AS patient, d.name AS doctor,
               a.appointment_date, a.status
        FROM appointments a
        JOIN patients p ON a.patient_id = p.patient_id
        JOIN doctors  d ON a.doctor_id  = d.doctor_id
        WHERE a.patient_id = ?
        ORDER BY a.appointment_date DESC LIMIT 5`, [pid]);
    } else if (role === 'doctor') {
      const did = req.session.user.ref_id;
      [recent] = await db.query(`
        SELECT a.appointment_id, p.name AS patient, d.name AS doctor,
               a.appointment_date, a.status
        FROM appointments a
        JOIN patients p ON a.patient_id = p.patient_id
        JOIN doctors  d ON a.doctor_id  = d.doctor_id
        WHERE a.doctor_id = ?
        ORDER BY a.appointment_date DESC LIMIT 5`, [did]);
    } else {
      [recent] = await db.query(`
        SELECT a.appointment_id, p.name AS patient, d.name AS doctor,
               a.appointment_date, a.status
        FROM appointments a
        JOIN patients p ON a.patient_id = p.patient_id
        JOIN doctors  d ON a.doctor_id  = d.doctor_id
        ORDER BY a.appointment_date DESC LIMIT 5`);
    }

    res.render('index', { patients, doctors, appointments, prescriptions, recent });
  } catch (err) {
    console.error(err);
    res.status(500).send('Database error: ' + err.message);
  }
});

app.listen(PORT, () => {
  console.log(`\n✅  MediTrack running at http://localhost:${PORT}\n`);
});
