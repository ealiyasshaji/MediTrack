# 🏥 MediTrack — Patient Management System
**Web-Based Patient Management System** built with Node.js, Express, EJS, and MySQL.

Demonstrates: DDL, DML, Multi-table JOINs, Aggregate Functions, Views, Triggers, Integrity Constraints.

---

## ⚙️ Prerequisites
- [Node.js](https://nodejs.org/) v16 or newer
- MySQL 8.x installed locally (without XAMPP)

---

## 🚀 Setup (Step-by-Step)

### 1. Open the project in VS Code
```
File → Open Folder → select `patient-management`
```

### 2. Set your MySQL password in `db.js`
Open `db.js` and change the password line:
```js
password: process.env.DB_PASS || '',   // ← put your MySQL root password here
```

### 3. Import the database schema
Open your terminal (in VS Code: `Ctrl+`` `) and run:
```bash
mysql -u root -p < schema.sql
```
This creates the `patient_mgmt` database with all tables, views, triggers, and 50+ seed records.

### 4. Install Node dependencies
```bash
npm install
```

### 5. Start the server
```bash
npm start
```
Or for auto-reload during development:
```bash
npm run dev
```

### 6. Open in browser
```
http://localhost:3000
```

---

## 📁 Project Structure
```
patient-management/
├── server.js              # Express app entry point
├── db.js                  # MySQL connection pool
├── schema.sql             # Full DB setup (DDL + Seed data)
├── package.json
├── routes/
│   ├── patients.js
│   ├── doctors.js
│   ├── appointments.js
│   ├── prescriptions.js
│   └── reports.js
├── views/
│   ├── index.ejs          # Dashboard
│   ├── partials/
│   ├── patients/
│   ├── doctors/
│   ├── appointments/
│   ├── prescriptions/
│   └── reports/
└── public/
    ├── css/style.css
    └── js/app.js
```

---

## 🗄️ Database Features Demonstrated

| Feature | Where Used |
|---|---|
| **DDL** | `schema.sql` — CREATE TABLE with constraints |
| **DML** | All CRUD routes — INSERT, UPDATE, DELETE |
| **Integrity Constraints** | PRIMARY KEY, FOREIGN KEY, UNIQUE, CHECK, NOT NULL, ENUM |
| **Multi-table JOINs** | Appointments list, Prescriptions list, Reports |
| **Aggregate Functions** | Reports page — COUNT, SUM, GROUP BY |
| **Views** | `vw_appointment_details`, `vw_doctor_workload`, `vw_patient_history` |
| **Triggers** | Status audit log, Prevent patient delete, Auto-complete appointment |

---

## 🔐 Triggers Explained
1. **`trg_appointment_status_audit`** — Logs every status change to `appointment_audit` table (visible in Reports → Audit Log)
2. **`trg_prevent_patient_delete`** — Blocks deletion of a patient who has upcoming scheduled appointments
3. **`trg_auto_complete_appointment`** — Automatically marks an appointment as `Completed` when a prescription is issued for it

## 👁️ Views Explained
1. **`vw_appointment_details`** — JOINs appointments + patients + doctors for display
2. **`vw_doctor_workload`** — Aggregated appointment counts per doctor
3. **`vw_patient_history`** — Full medical history per patient via LEFT JOINs

---

## 📊 Each Table Has 50+ Records
- `patients` — 52 records
- `doctors` — 15 records  
- `appointments` — 53 records
- `prescriptions` — 50 records
