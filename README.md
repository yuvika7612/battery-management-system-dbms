# 🔋 Battery Management System (DBMS Mini Project)

This project implements a complete **Battery Management System (BMS)** using
**MySQL (Database), SQL Triggers/Procedures/Functions, and Streamlit (Frontend UI)**.
It demonstrates relational database design, referential integrity, SQL automation,
and real-time visualization through a modern tech-themed UI.

This project satisfies **Review 1 → Review 4** requirements of the DBMS mini-project rubric at **PES University**.

---

## 📌 Project Overview

The Battery Management System allows users to:

- Add and manage batteries and connected devices
- Insert and monitor sensor readings (temperature, voltage, current)
- Automatically generate alerts using SQL triggers
- Log charge/discharge events using stored procedures
- Visualize system analytics such as average temperatures
- Manage Solar Panel ↔ Battery (M:N) power mapping
- Perform full CRUD operations through a Streamlit UI

The system integrates **database logic** + **frontend UI** for real-time monitoring.

---

## 🧱 Database Architecture

The MySQL schema includes the following normalized tables:

### ✔ Entities
- **UserAccount** – Users with roles (Admin, Tech, Operator, Viewer)
- **Battery** – Chemistry, voltage, capacity, health
- **SensorReading** – Timestamped telemetry data
- **SystemAlert** – Auto-generated alerts
- **LoadDevice** – Devices linked to batteries
- **SolarPanel** – Solar panel details
- **Powers** – M:N mapping (SolarPanel ↔ Battery)
- **ChargeDischargeEvent** – Event logs with user + timestamp

### ✔ Relationships
- 1:N → Battery → SensorReading
- 1:N → Battery → SystemAlert
- 1:N → Battery → LoadDevice
- 1:N → Battery → ChargeDischargeEvent
- M:N → SolarPanel ↔ Battery (via Powers)
- Self-referencing → UserAccount (Supervisor hierarchy)

### ✔ ER Diagram
Included in the project report.

---

## ⚙️ SQL Features Implemented

### ⭐ **1. SQL Trigger**
`trg_high_temp_alert`
Automatically inserts a **CRITICAL alert** into `SystemAlert` whenever a new `SensorReading` has **Temperature > 45°C**.

### ⭐ **2. Stored Procedure**
`sp_log_event(battery_id, user_id, type, amount)`
Simplifies logging charge/discharge activity.

### ⭐ **3. User-Defined Function**
`fn_avg_temp(battery_id)`
Returns the **average temperature** for a given battery using the `SensorReading` table.

### ⭐ **4. Referential Integrity**
All battery relations use:

```sql
ON DELETE CASCADE
```

Deleting a battery automatically deletes:
- Sensor readings
- Alerts
- Load devices
- Powers mappings
- Charge/discharge events

---

## 🔗 Referential Integrity (Cascade Delete)

The database enforces strong referential integrity using:

```sql
ON DELETE CASCADE
```

When a battery is deleted, all dependent child records are automatically removed:

🟢 Sensor readings
🟢 Alerts
🟢 Load devices
🟢 Powers (SolarPanel ↔ Battery mappings)
🟢 Charge/discharge events

This ensures there are no orphan rows, and the database always stays consistent.

---

## 🖥 Streamlit Web Application

The frontend is built using Streamlit, providing a clean, real-time dashboard for interacting with the MySQL database.

### ✔ Key UI Features

**Dashboard Overview**
Total batteries, active alerts, average battery health

**Add Battery**
Insert new battery details

**View / Manage Batteries**
View all batteries
Delete a battery (demonstrates cascading delete)

**Add Sensor Reading**
Insert telemetry
Auto-creates CRITICAL alert if temperature > 45°C (trigger)

**System Alerts**
View all seeded + trigger-generated alerts sorted by timestamp

**Analytics Dashboard**
Plotly bar chart visualizing Average Temperature per Battery

**Charge/Discharge Logging**
Verified using stored procedure `sp_log_event`

**Solar Panel Mapping**
M:N relationship shown via the Powers table

### ✔ Tech Theme

A futuristic neon green cyber theme created using custom CSS inside Streamlit.

---

## 🚀 Running the Project Locally

### 1️⃣ Install Dependencies
```bash
pip install streamlit mysql-connector-python pandas plotly
```

### 2️⃣ Import SQL File

Inside MySQL:
```sql
SOURCE bms.sql;
```

Or using terminal:
```bash
mysql -u root -p < bms.sql
```

### 3️⃣ Update Credentials in app.py
```python
conn = mysql.connector.connect(
    host="localhost",
    user="root",
    password="yourpassword",
    database="bms"
)
```

### 4️⃣ Run the Streamlit App
```bash
python -m streamlit run app.py
```

The app will open automatically at:

👉 http://localhost:8501/

---

## 📂 Project Structure
```
├── app.py
├── bms.sql
├── README.md
└── screenshots/         # optional screenshot folder
```

---

## 🧪 Sample SQL Snippets

### Stored Procedure
```sql
CALL sp_log_event(6, 2, 'CHARGE', 15.5);
```

### Function
```sql
SELECT fn_avg_temp(6);
```

### Trigger Test
```sql
INSERT INTO SensorReading
(Battery_ID, Timestamp, Voltage, Current, Temperature)
VALUES (6, NOW(), 320.0, 10.0, 55.0);
```

---

## 📜 License

This project is created as part of DBMS Laboratory – PES University (2024–25).

---

## 👥 Authors

**Team Members**
**Section**
**Semester 3**
**PES University**
