const mysql = require('mysql2');

const pool = mysql.createPool({
  host:     process.env.DB_HOST     || 'localhost',
  user:     process.env.DB_USER     || 'root',
  password: process.env.DB_PASS     || 'Mysql25',        // ← Change to your MySQL password
  database: process.env.DB_NAME     || 'patient_mgmt',
  waitForConnections: true,
  connectionLimit: 10,
});

module.exports = pool.promise();
