DROP DATABASE IF EXISTS patient_mgmt;
CREATE DATABASE patient_mgmt CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE patient_mgmt;

CREATE TABLE doctors (
  doctor_id     INT AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(100)  NOT NULL,
  specialization VARCHAR(100) NOT NULL,
  phone         VARCHAR(15)   NOT NULL UNIQUE,
  email         VARCHAR(100)  NOT NULL UNIQUE,
  experience_yrs INT          NOT NULL CHECK (experience_yrs >= 0),
  created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE patients (
  patient_id    INT AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(100)  NOT NULL,
  dob           DATE          NOT NULL,
  gender        ENUM('Male','Female','Other') NOT NULL,
  blood_group   ENUM('A+','A-','B+','B-','AB+','AB-','O+','O-') NOT NULL,
  phone         VARCHAR(15)   NOT NULL UNIQUE,
  email         VARCHAR(100),
  address       TEXT,
  created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE appointments (
  appointment_id  INT AUTO_INCREMENT PRIMARY KEY,
  patient_id      INT  NOT NULL,
  doctor_id       INT  NOT NULL,
  appointment_date DATETIME NOT NULL,
  reason          VARCHAR(255),
  status          ENUM('Scheduled','Completed','Cancelled') DEFAULT 'Scheduled',
  created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE RESTRICT,
  FOREIGN KEY (doctor_id)  REFERENCES doctors(doctor_id)   ON DELETE RESTRICT
);

CREATE TABLE prescriptions (
  prescription_id INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id  INT  NOT NULL UNIQUE,
  diagnosis       TEXT NOT NULL,
  medicine        TEXT NOT NULL,
  dosage          VARCHAR(255) NOT NULL,
  notes           TEXT,
  issued_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE
);

CREATE TABLE appointment_audit (
  audit_id     INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id INT,
  old_status   VARCHAR(20),
  new_status   VARCHAR(20),
  changed_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DELIMITER $$

-- Trigger 1: Log status changes on appointments
CREATE TRIGGER trg_appointment_status_audit
AFTER UPDATE ON appointments
FOR EACH ROW
BEGIN
  IF OLD.status <> NEW.status THEN
    INSERT INTO appointment_audit (appointment_id, old_status, new_status)
    VALUES (NEW.appointment_id, OLD.status, NEW.status);
  END IF;
END$$

-- Trigger 2: Prevent deletion of a patient who has future scheduled appointments
CREATE TRIGGER trg_prevent_patient_delete
BEFORE DELETE ON patients
FOR EACH ROW
BEGIN
  DECLARE cnt INT;
  SELECT COUNT(*) INTO cnt
  FROM appointments
  WHERE patient_id = OLD.patient_id
    AND status = 'Scheduled'
    AND appointment_date > NOW();
  IF cnt > 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Cannot delete patient with upcoming scheduled appointments.';
  END IF;
END$$

-- Trigger 3: Auto-mark appointment as Completed when a prescription is added
CREATE TRIGGER trg_auto_complete_appointment
AFTER INSERT ON prescriptions
FOR EACH ROW
BEGIN
  UPDATE appointments
  SET status = 'Completed'
  WHERE appointment_id = NEW.appointment_id;
END$$

DELIMITER ;

CREATE VIEW vw_appointment_details AS
SELECT
  a.appointment_id,
  p.name          AS patient_name,
  p.blood_group,
  d.name          AS doctor_name,
  d.specialization,
  a.appointment_date,
  a.reason,
  a.status
FROM appointments a
JOIN patients p ON a.patient_id = p.patient_id
JOIN doctors  d ON a.doctor_id  = d.doctor_id;

CREATE VIEW vw_doctor_workload AS
SELECT
  d.doctor_id,
  d.name          AS doctor_name,
  d.specialization,
  COUNT(a.appointment_id)                                    AS total_appointments,
  SUM(a.status = 'Completed')                                AS completed,
  SUM(a.status = 'Scheduled')                                AS scheduled,
  SUM(a.status = 'Cancelled')                                AS cancelled
FROM doctors d
LEFT JOIN appointments a ON d.doctor_id = a.doctor_id
GROUP BY d.doctor_id, d.name, d.specialization;

CREATE VIEW vw_patient_history AS
SELECT
  p.patient_id,
  p.name          AS patient_name,
  p.gender,
  p.blood_group,
  a.appointment_date,
  a.status,
  a.reason,
  pr.diagnosis,
  pr.medicine,
  pr.dosage
FROM patients p
LEFT JOIN appointments  a  ON p.patient_id     = a.patient_id
LEFT JOIN prescriptions pr ON a.appointment_id = pr.appointment_id;

INSERT INTO doctors (name, specialization, phone, email, experience_yrs) VALUES
('Dr. Arun Menon',       'Cardiology',       '9400001001', 'arun.menon@hospital.com',     15),
('Dr. Priya Nair',       'Neurology',        '9400001002', 'priya.nair@hospital.com',     12),
('Dr. Suresh Kumar',     'Orthopedics',      '9400001003', 'suresh.kumar@hospital.com',   10),
('Dr. Divya Pillai',     'Pediatrics',       '9400001004', 'divya.pillai@hospital.com',   8),
('Dr. Rahul Sharma',     'Dermatology',      '9400001005', 'rahul.sharma@hospital.com',   7),
('Dr. Anitha George',    'Gynecology',       '9400001006', 'anitha.george@hospital.com',  14),
('Dr. Biju Thomas',      'General Medicine', '9400001007', 'biju.thomas@hospital.com',    20),
('Dr. Meera Krishnan',   'ENT',              '9400001008', 'meera.krishnan@hospital.com', 9),
('Dr. Sanjay Patel',     'Ophthalmology',    '9400001009', 'sanjay.patel@hospital.com',   11),
('Dr. Lakshmi Raj',      'Psychiatry',       '9400001010', 'lakshmi.raj@hospital.com',    6),
('Dr. Vinod Nambiar',    'Nephrology',       '9400001011', 'vinod.nambiar@hospital.com',  13),
('Dr. Smitha Varma',     'Endocrinology',    '9400001012', 'smitha.varma@hospital.com',   5),
('Dr. Ajith Kurian',     'Pulmonology',      '9400001013', 'ajith.kurian@hospital.com',   17),
('Dr. Nisha Mohan',      'Rheumatology',     '9400001014', 'nisha.mohan@hospital.com',    4),
('Dr. Prakash Iyer',     'Gastroenterology', '9400001015', 'prakash.iyer@hospital.com',   19);

INSERT INTO patients (name, dob, gender, blood_group, phone, email, address) VALUES
('Rajesh Babu',       '1985-03-12', 'Male',   'O+',  '9800001001', 'rajesh@email.com',    'Kochi, Kerala'),
('Anu Suresh',        '1992-07-25', 'Female', 'A+',  '9800001002', 'anu@email.com',       'Thrissur, Kerala'),
('Mohammed Iqbal',    '1978-11-08', 'Male',   'B+',  '9800001003', 'iqbal@email.com',     'Kozhikode, Kerala'),
('Sreelakshmi T',     '2001-04-15', 'Female', 'AB+', '9800001004', 'sreelakshmi@email.com','Trivandrum, Kerala'),
('Vijay Nair',        '1965-09-30', 'Male',   'O-',  '9800001005', 'vijay@email.com',     'Palakkad, Kerala'),
('Deepa Krishnan',    '1990-01-20', 'Female', 'A-',  '9800001006', 'deepa@email.com',     'Ernakulam, Kerala'),
('Arun Gopinath',     '1983-06-11', 'Male',   'B-',  '9800001007', 'arun@email.com',      'Kollam, Kerala'),
('Shobha Pillai',     '1975-12-03', 'Female', 'O+',  '9800001008', 'shobha@email.com',    'Alappuzha, Kerala'),
('Sunil Thomas',      '1998-02-28', 'Male',   'AB-', '9800001009', 'sunil@email.com',     'Kannur, Kerala'),
('Preethi Menon',     '1988-08-17', 'Female', 'A+',  '9800001010', 'preethi@email.com',   'Malappuram, Kerala'),
('George Mathew',     '1970-05-22', 'Male',   'B+',  '9800001011', 'george@email.com',    'Pathanamthitta, Kerala'),
('Raji Kumari',       '1995-10-10', 'Female', 'O+',  '9800001012', 'raji@email.com',      'Idukki, Kerala'),
('Anoop Chandran',    '1987-03-07', 'Male',   'A+',  '9800001013', 'anoop@email.com',     'Wayanad, Kerala'),
('Sindhu Rajan',      '2003-07-14', 'Female', 'O-',  '9800001014', 'sindhu@email.com',    'Kasaragod, Kerala'),
('Ravi Shankar',      '1960-11-25', 'Male',   'B+',  '9800001015', 'ravi@email.com',      'Kottayam, Kerala'),
('Lakshmi Devi',      '1993-04-01', 'Female', 'A-',  '9800001016', 'lakshmi@email.com',   'Kochi, Kerala'),
('Manoj Kumar',       '1980-09-18', 'Male',   'AB+', '9800001017', 'manoj@email.com',     'Thrissur, Kerala'),
('Anitha Philip',     '1997-06-29', 'Female', 'B-',  '9800001018', 'anitha@email.com',    'Kozhikode, Kerala'),
('Sreekanth V',       '1973-01-15', 'Male',   'O+',  '9800001019', 'sreekanth@email.com', 'Trivandrum, Kerala'),
('Parvathy Nair',     '2000-12-05', 'Female', 'A+',  '9800001020', 'parvathy@email.com',  'Palakkad, Kerala'),
('Bibin Jose',        '1991-08-23', 'Male',   'O+',  '9800001021', 'bibin@email.com',     'Ernakulam, Kerala'),
('Kavitha Ramesh',    '1984-02-14', 'Female', 'B+',  '9800001022', 'kavitha@email.com',   'Kollam, Kerala'),
('Sijo Augustine',    '1976-07-07', 'Male',   'AB+', '9800001023', 'sijo@email.com',      'Alappuzha, Kerala'),
('Divya Mohan',       '1999-03-31', 'Female', 'O-',  '9800001024', 'divya@email.com',     'Kannur, Kerala'),
('Pramod K',          '1969-10-20', 'Male',   'A+',  '9800001025', 'pramod@email.com',    'Malappuram, Kerala'),
('Neethu Varghese',   '1994-05-09', 'Female', 'B-',  '9800001026', 'neethu@email.com',    'Pathanamthitta, Kerala'),
('Shibu Mathew',      '1982-12-27', 'Male',   'O+',  '9800001027', 'shibu@email.com',     'Idukki, Kerala'),
('Ambika Subramaniam','1967-04-16', 'Female', 'A-',  '9800001028', 'ambika@email.com',    'Wayanad, Kerala'),
('Vineet Nair',       '2002-09-02', 'Male',   'AB-', '9800001029', 'vineet@email.com',    'Kasaragod, Kerala'),
('Rekha Pillai',      '1986-06-18', 'Female', 'B+',  '9800001030', 'rekha@email.com',     'Kottayam, Kerala'),
('Jithin Raj',        '1979-01-11', 'Male',   'O+',  '9800001031', 'jithin@email.com',    'Kochi, Kerala'),
('Soumya Krishnan',   '1996-07-24', 'Female', 'A+',  '9800001032', 'soumya@email.com',    'Thrissur, Kerala'),
('Ajeesh Kumar',      '1989-11-13', 'Male',   'B+',  '9800001033', 'ajeesh@email.com',    'Kozhikode, Kerala'),
('Meenu George',      '1972-03-05', 'Female', 'O-',  '9800001034', 'meenu@email.com',     'Trivandrum, Kerala'),
('Renjith V',         '1963-08-30', 'Male',   'A-',  '9800001035', 'renjith@email.com',   'Palakkad, Kerala'),
('Shyma Fathima',     '1998-05-21', 'Female', 'AB+', '9800001036', 'shyma@email.com',     'Ernakulam, Kerala'),
('Binu Thomas',       '1974-10-08', 'Male',   'B-',  '9800001037', 'binu@email.com',      'Kollam, Kerala'),
('Aswathy Nair',      '2004-02-17', 'Female', 'O+',  '9800001038', 'aswathy@email.com',   'Alappuzha, Kerala'),
('Krishnakumar M',    '1981-06-04', 'Male',   'A+',  '9800001039', 'krishna@email.com',   'Kannur, Kerala'),
('Sreeja Mohan',      '1993-12-22', 'Female', 'B+',  '9800001040', 'sreeja@email.com',    'Malappuram, Kerala'),
('Sajith Paulose',    '1968-04-10', 'Male',   'O+',  '9800001041', 'sajith@email.com',    'Pathanamthitta, Kerala'),
('Liji Varghese',     '2001-09-27', 'Female', 'A-',  '9800001042', 'liji@email.com',      'Idukki, Kerala'),
('Sajeev Nambiar',    '1977-07-16', 'Male',   'AB+', '9800001043', 'sajeev@email.com',    'Wayanad, Kerala'),
('Chithra Raj',       '1990-01-30', 'Female', 'O-',  '9800001044', 'chithra@email.com',   'Kasaragod, Kerala'),
('Unnikrishnan P',    '1985-11-19', 'Male',   'B+',  '9800001045', 'unni@email.com',      'Kottayam, Kerala'),
('Jessymol Antony',   '1971-03-08', 'Female', 'A+',  '9800001046', 'jessy@email.com',     'Kochi, Kerala'),
('Pratheesh S',       '2000-08-25', 'Male',   'O+',  '9800001047', 'pratheesh@email.com', 'Thrissur, Kerala'),
('Bindu Nair',        '1966-05-14', 'Female', 'B-',  '9800001048', 'bindu@email.com',     'Kozhikode, Kerala'),
('Albin Joseph',      '1995-10-03', 'Male',   'AB-', '9800001049', 'albin@email.com',     'Trivandrum, Kerala'),
('Vidya Chandran',    '1983-02-20', 'Female', 'A-',  '9800001050', 'vidya@email.com',     'Palakkad, Kerala'),
('Rajan Kutty',       '1958-06-06', 'Male',   'O+',  '9800001051', 'rajan@email.com',     'Ernakulam, Kerala'),
('Sunitha Mohan',     '1988-12-12', 'Female', 'B+',  '9800001052', 'sunitha@email.com',   'Kollam, Kerala');

INSERT INTO appointments (patient_id, doctor_id, appointment_date, reason, status) VALUES
(1,  1,  '2024-11-01 09:00:00', 'Chest pain',              'Completed'),
(2,  4,  '2024-11-02 10:00:00', 'Child fever',             'Completed'),
(3,  7,  '2024-11-03 11:00:00', 'General checkup',         'Completed'),
(4,  6,  '2024-11-04 09:30:00', 'Menstrual issues',        'Completed'),
(5,  3,  '2024-11-05 14:00:00', 'Knee pain',               'Completed'),
(6,  2,  '2024-11-06 10:30:00', 'Headache',                'Completed'),
(7,  5,  '2024-11-07 11:00:00', 'Skin rash',               'Completed'),
(8,  8,  '2024-11-08 09:00:00', 'Ear infection',           'Completed'),
(9,  9,  '2024-11-09 15:00:00', 'Blurred vision',          'Completed'),
(10, 10, '2024-11-10 10:00:00', 'Anxiety',                 'Completed'),
(11, 11, '2024-11-11 11:30:00', 'Kidney stones',           'Completed'),
(12, 12, '2024-11-12 09:00:00', 'Thyroid checkup',         'Completed'),
(13, 13, '2024-11-13 14:00:00', 'Cough & cold',            'Completed'),
(14, 14, '2024-11-14 10:00:00', 'Joint pain',              'Completed'),
(15, 15, '2024-11-15 11:00:00', 'Stomach pain',            'Completed'),
(16,  1, '2024-11-16 09:30:00', 'High BP',                 'Completed'),
(17,  2, '2024-11-17 10:00:00', 'Migraine',                'Completed'),
(18,  3, '2024-11-18 14:30:00', 'Fracture follow-up',      'Completed'),
(19,  4, '2024-11-19 09:00:00', 'Vaccination',             'Completed'),
(20,  5, '2024-11-20 11:00:00', 'Acne',                    'Completed'),
(21,  6, '2024-11-21 10:00:00', 'Pregnancy checkup',       'Completed'),
(22,  7, '2024-11-22 09:00:00', 'Diabetes follow-up',      'Completed'),
(23,  8, '2024-11-23 14:00:00', 'Sinus',                   'Completed'),
(24,  9, '2024-11-24 10:30:00', 'Eye checkup',             'Completed'),
(25, 10, '2024-11-25 11:00:00', 'Depression',              'Completed'),
(26, 11, '2024-12-01 09:00:00', 'Dialysis consult',        'Completed'),
(27, 12, '2024-12-02 10:00:00', 'Hormone imbalance',       'Completed'),
(28, 13, '2024-12-03 11:30:00', 'Breathing issues',        'Completed'),
(29, 14, '2024-12-04 09:00:00', 'Arthritis',               'Completed'),
(30, 15, '2024-12-05 14:00:00', 'Acid reflux',             'Completed'),
(31,  1, '2024-12-06 10:00:00', 'Cardiac screening',       'Completed'),
(32,  2, '2024-12-07 11:00:00', 'Epilepsy follow-up',      'Completed'),
(33,  3, '2024-12-08 09:30:00', 'Back pain',               'Completed'),
(34,  4, '2024-12-09 10:00:00', 'Pediatric asthma',        'Cancelled'),
(35,  5, '2024-12-10 14:00:00', 'Eczema',                  'Completed'),
(36,  6, '2024-12-11 09:00:00', 'Infertility consult',     'Completed'),
(37,  7, '2024-12-12 11:00:00', 'Fatigue',                 'Completed'),
(38,  8, '2024-12-13 10:30:00', 'Hearing loss',            'Completed'),
(39,  9, '2024-12-14 09:00:00', 'Glaucoma',                'Completed'),
(40, 10, '2024-12-15 14:00:00', 'Insomnia',                'Completed'),
(41, 11, '2025-01-05 09:00:00', 'UTI',                     'Completed'),
(42, 12, '2025-01-06 10:00:00', 'Diabetes management',     'Completed'),
(43, 13, '2025-01-07 11:00:00', 'Asthma',                  'Completed'),
(44, 14, '2025-01-08 09:30:00', 'Lupus follow-up',         'Completed'),
(45, 15, '2025-01-09 14:00:00', 'IBS',                     'Completed'),
(46,  1, '2025-01-10 10:00:00', 'Palpitations',            'Completed'),
(47,  2, '2025-01-11 11:00:00', 'Memory issues',           'Completed'),
(48,  3, '2025-01-12 09:00:00', 'Sports injury',           'Completed'),
(49,  4, '2025-01-13 10:30:00', 'Growth concerns',         'Completed'),
(50, 14, '2025-01-14 14:00:00', 'Psoriasis',               'Completed'),
(51,  1, '2026-04-15 09:00:00', 'Cardiac follow-up',       'Scheduled'),
(52,  7, '2026-04-16 10:00:00', 'Annual checkup',          'Scheduled'),
(1,   2, '2026-04-17 11:00:00', 'Headache follow-up',      'Scheduled');

INSERT INTO prescriptions (appointment_id, diagnosis, medicine, dosage, notes) VALUES
(1,  'Angina Pectoris',       'Nitroglycerin, Aspirin',         '0.4mg SL PRN, 75mg OD',     'Avoid strenuous activity'),
(2,  'Viral fever',           'Paracetamol, ORS',               '500mg TID, as needed',      'Plenty of fluids'),
(3,  'Hypertension',          'Amlodipine',                     '5mg OD',                    'Low salt diet'),
(4,  'Dysmenorrhea',          'Ibuprofen, Mefenamic acid',      '400mg TID',                 'Apply warm compress'),
(5,  'Osteoarthritis Knee',   'Diclofenac, Calcium',            '50mg BD, 500mg OD',         'Physiotherapy advised'),
(6,  'Migraine',              'Sumatriptan, Metoclopramide',    '50mg PRN',                  'Avoid bright lights'),
(7,  'Contact Dermatitis',    'Hydrocortisone cream, Cetirizine','Apply BD, 10mg OD',         'Avoid allergen'),
(8,  'Otitis Media',          'Amoxicillin, Paracetamol',       '500mg TID, 500mg TID',      'Complete the course'),
(9,  'Refractive Error',      'Spectacle prescription',         'As prescribed',             'Review in 6 months'),
(10, 'Generalised Anxiety',   'Escitalopram, Clonazepam',       '10mg OD, 0.5mg BD',         'Therapy recommended'),
(11, 'Renal Calculi',         'Tamsulosin, Alkalinizers',       '0.4mg OD, BD',              'High fluid intake'),
(12, 'Hypothyroidism',        'Levothyroxine',                  '50mcg OD',                  'Take on empty stomach'),
(13, 'Acute Bronchitis',      'Azithromycin, Salbutamol inhaler','500mg OD x5 days',          'Steam inhalation'),
(14, 'Rheumatoid Arthritis',  'Methotrexate, Folic Acid',       '7.5mg weekly, 5mg OD',      'Monthly blood tests'),
(15, 'Peptic Ulcer',          'Omeprazole, Antacid',            '20mg BD, after meals',      'Avoid spicy food'),
(16, 'Stage-2 Hypertension',  'Losartan, Hydrochlorothiazide',  '50mg OD, 12.5mg OD',        'Monitor BP daily'),
(17, 'Chronic Migraine',      'Topiramate, Rizatriptan',        '25mg BD, 10mg PRN',         'Avoid triggers'),
(18, 'Post-fracture rehab',   'Calcium + D3, Ibuprofen',        '1000mg OD, 400mg TID',      'Physiotherapy'),
(19, 'Routine vaccination',   'MMR vaccine',                    'Single dose',               'Next booster in 5 years'),
(20, 'Acne Vulgaris',         'Tretinoin cream, Doxycycline',   'Apply OD, 100mg OD',        'Sunscreen mandatory'),
(21, 'Pregnancy 2nd trimester','Folic Acid, Iron, Calcium',     'OD each',                   'Regular antenatal checkup'),
(22, 'Type-2 Diabetes',       'Metformin, Glipizide',           '500mg BD, 5mg OD',          'Diabetic diet'),
(23, 'Chronic Sinusitis',     'Amoxiclav, Nasal spray',         '625mg BD, BD',              'Saline rinse'),
(24, 'Dry Eye Syndrome',      'Artificial tears, Omega-3',      '2 drops QID, 1g OD',        'Limit screen time'),
(25, 'Major Depression',      'Sertraline, Alprazolam',         '50mg OD, 0.25mg BD',        'Counselling sessions'),
(26, 'CKD Stage 3',           'Erythropoietin, Iron sucrose',   'As per protocol',           'Dialysis if worsens'),
(27, 'PCOS',                  'Metformin, OCP',                 '500mg BD, OD',              'Weight management'),
(28, 'Bronchial Asthma',      'Budesonide inhaler, Montelukast','2 puffs BD, 10mg OD',       'Avoid triggers'),
(29, 'Ankylosing Spondylitis','Indomethacin, Sulfasalazine',    '25mg TID, 500mg BD',        'Exercise daily'),
(30, 'GERD',                  'Pantoprazole, Domperidone',      '40mg OD, 10mg BD',          'Elevate bed head'),
(31, 'Aortic Stenosis',       'Digoxin, Furosemide',            '0.25mg OD, 40mg OD',        'Cardiology follow-up'),
(32, 'Epilepsy',              'Phenytoin, Valproate',           '100mg BD, 200mg BD',        'No driving'),
(33, 'Lumbar Disc Herniation','Pregabalin, Muscle relaxant',   '75mg BD, BD',               'Physio + rest'),
(35, 'Atopic Eczema',         'Mometasone cream, Antihistamine','Apply OD, 10mg OD',         'Moisturise regularly'),
(36, 'Endometriosis',         'Dienogest',                      '2mg OD',                    'Follow-up in 3 months'),
(37, 'Iron Deficiency Anaemia','Ferrous sulphate, Vitamin C',   '200mg BD, 500mg OD',        'Iron-rich diet'),
(38, 'Sensorineural Hearing', 'Betahistine, Multivitamin',      '16mg TID, OD',              'Hearing aid consult'),
(39, 'Open Angle Glaucoma',   'Timolol eye drops, Brimonidine', '1 drop BD, 1 drop BD',      'IOP monitoring'),
(40, 'Insomnia',              'Melatonin, Zolpidem',            '3mg OD, 5mg HS',            'Sleep hygiene advice'),
(41, 'UTI',                   'Nitrofurantoin, Cranberry',      '100mg BD x7 days',          'High fluid intake'),
(42, 'Type-2 Diabetes',       'Sitagliptin, Metformin',         '100mg OD, 1g BD',           'HbA1c every 3 months'),
(43, 'Asthma Exacerbation',   'Prednisolone, Salbutamol',       '40mg OD x5, PRN',           'Nebulisation if severe'),
(44, 'Lupus (SLE)',           'Hydroxychloroquine, Prednisolone','200mg BD, 10mg OD',         'Avoid sunlight'),
(45, 'Irritable Bowel Syndrome','Mebeverine, Probiotics',       '135mg TID, OD',             'High fibre diet'),
(46, 'Atrial Fibrillation',   'Warfarin, Metoprolol',           'As per INR, 25mg BD',       'INR monitoring'),
(47, 'Alzheimers Early',      'Donepezil, Memantine',           '5mg OD, 5mg OD',            'Cognitive therapy'),
(48, 'ACL Tear',              'Ibuprofen, Calcium',             '400mg TID, 500mg OD',       'Surgery may be needed'),
(49, 'Short Stature',         'Growth hormone (refer)',         'As per specialist',         'Endocrinology referral'),
(50, 'Psoriasis',             'Calcipotriol cream, Methotrexate','Apply BD, 10mg weekly',     'Phototherapy option');

CREATE TABLE users (
  user_id       INT AUTO_INCREMENT PRIMARY KEY,
  username      VARCHAR(50)  NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role          ENUM('admin','doctor','patient') NOT NULL,
  display_name  VARCHAR(100) NOT NULL,
  ref_id        INT DEFAULT NULL,  -- links to doctor_id or patient_id
  created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO users (username, password_hash, role, display_name, ref_id) VALUES
('admin',        'Admin123', 'admin',   'System Admin',      NULL),

('dr.arun',      'Dr123', 'doctor',  'Dr. Arun Menon',    1),
('dr.priya',     'Dr123', 'doctor',  'Dr. Priya Nair',    2),
('dr.suresh',    'Dr123', 'doctor',  'Dr. Suresh Kumar',  3),
('dr.divya',     'Dr123', 'doctor',  'Dr. Divya Pillai',  4),
('dr.rahul',     'Dr123', 'doctor',  'Dr. Rahul Sharma',  5),

('rajesh.babu',  'Patient123', 'patient', 'Rajesh Babu',       1),
('anu.suresh',   'Patient123', 'patient', 'Anu Suresh',        2),
('m.iqbal',      'Patient123', 'patient', 'Mohammed Iqbal',    3),
('sreelakshmi',  'Patient123', 'patient', 'Sreelakshmi T',     4),
('vijay.nair',   'Patient123', 'patient', 'Vijay Nair',        5);
