const express = require('express');
const router  = express.Router();
const db      = require('../db');

// GET /auth/login — show role selector
router.get('/login', (req, res) => {
  if (req.session.user) return res.redirect('/');
  res.render('auth/login-select');
});

// GET /auth/login/:role
router.get('/login/:role', (req, res) => {
  const { role } = req.params;
  if (!['admin', 'doctor', 'patient'].includes(role)) return res.redirect('/auth/login');
  if (req.session.user) return res.redirect('/');
  res.render('auth/login-form', { role, error: null, username: '' });
});

// POST /auth/login/:role
router.post('/login/:role', async (req, res) => {
  const { role } = req.params;
  const { username, password } = req.body;

  try {
    // Fetch user by username + role only, then compare password manually
    const [[user]] = await db.query(
      'SELECT * FROM users WHERE username = ? AND role = ?',
      [username.trim(), role]
    );

    if (!user || user.password_hash !== password) {
      return res.render('auth/login-form', {
        role,
        error: 'Invalid username or password.',
        username
      });
    }

    req.session.user = {
      user_id:      user.user_id,
      username:     user.username,
      role:         user.role,
      ref_id:       user.ref_id,
      display_name: user.display_name
    };

    res.redirect('/');
  } catch (err) {
    console.error('Login error:', err);
    res.render('auth/login-form', {
      role,
      error: 'Server error: ' + err.message,
      username
    });
  }
});

// POST /auth/logout
router.post('/logout', (req, res) => {
  req.session.destroy(() => res.redirect('/auth/login'));
});

module.exports = router;
