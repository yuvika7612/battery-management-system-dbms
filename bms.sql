CREATE DATABASE bms CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE bms;

-- ===== USER (self-referencing supervisor) =====
CREATE TABLE UserAccount (
  User_ID        INT AUTO_INCREMENT PRIMARY KEY,
  FirstName      VARCHAR(60)  NOT NULL,
  LastName       VARCHAR(60)  NOT NULL,
  Name           VARCHAR(130) GENERATED ALWAYS AS (CONCAT(FirstName,' ',LastName)) STORED,
  Email          VARCHAR(120) NOT NULL UNIQUE,
  Role           ENUM('ADMIN','TECH','OPERATOR','VIEWER') NOT NULL DEFAULT 'OPERATOR',
  Supervisor_ID  INT NULL,
  CONSTRAINT fk_user_supervisor
    FOREIGN KEY (Supervisor_ID) REFERENCES UserAccount(User_ID)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- ===== BATTERY =====
CREATE TABLE Battery (
  Battery_ID     INT AUTO_INCREMENT PRIMARY KEY,
  Chemistry      ENUM('NMC','LFP','NCA','LCO','LTO') NOT NULL,
  Voltage        DECIMAL(7,2) NOT NULL,          -- nominal/system voltage
  Capacity       DECIMAL(9,2) NOT NULL,          -- Ah or Wh (pick one for your lab)
  Status         ENUM('IN_SERVICE','FAULTED','RETIRED','MAINTENANCE') NOT NULL DEFAULT 'IN_SERVICE',
  BatteryHealth  DECIMAL(5,2) NOT NULL DEFAULT 100.00  -- SOH %
) ENGINE=InnoDB;

-- ===== LOAD DEVICE (Battery 1 --- N LoadDevice) =====
CREATE TABLE LoadDevice (
  Device_ID      INT AUTO_INCREMENT PRIMARY KEY,
  Battery_ID     INT NOT NULL,
  Type           VARCHAR(60) NOT NULL,           -- e.g., "Inverter", "Motor"
  PowerRating    DECIMAL(9,2) NOT NULL,          -- Watts
  Status         ENUM('ON','OFF','FAULT') NOT NULL DEFAULT 'OFF',
  CONSTRAINT fk_loaddevice_battery
    FOREIGN KEY (Battery_ID) REFERENCES Battery(Battery_ID)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ===== SENSOR READING (Battery 1 --- N SensorReading) =====
CREATE TABLE SensorReading (
  Reading_ID     BIGINT AUTO_INCREMENT PRIMARY KEY,
  Battery_ID     INT NOT NULL,
  Timestamp      DATETIME NOT NULL,
  Voltage        DECIMAL(10,4) NULL,
  Current        DECIMAL(10,4) NULL,
  Temperature    DECIMAL(6,3)  NULL,
  CONSTRAINT fk_reading_battery
    FOREIGN KEY (Battery_ID) REFERENCES Battery(Battery_ID)
    ON UPDATE CASCADE ON DELETE CASCADE,
  KEY idx_reading_batt_ts (Battery_ID, Timestamp),
  KEY idx_reading_ts (Timestamp)
) ENGINE=InnoDB;

-- ===== SYSTEM ALERT (Battery 1 --- N SystemAlert) =====
CREATE TABLE SystemAlert (
  Alert_ID       BIGINT AUTO_INCREMENT PRIMARY KEY,
  Battery_ID     INT NOT NULL,
  Severity       ENUM('INFO','WARN','CRITICAL') NOT NULL,
  Description    VARCHAR(255) NOT NULL,
  Timestamp      DATETIME NOT NULL,
  CONSTRAINT fk_alert_battery
    FOREIGN KEY (Battery_ID) REFERENCES Battery(Battery_ID)
    ON UPDATE CASCADE ON DELETE CASCADE,
  KEY idx_alert_batt_ts (Battery_ID, Timestamp)
) ENGINE=InnoDB;

-- ===== SOLAR PANEL =====
CREATE TABLE SolarPanel (
  Panel_ID       INT AUTO_INCREMENT PRIMARY KEY,
  Wattage        INT NOT NULL,                   -- STC wattage
  Efficiency     DECIMAL(5,2) NOT NULL,          -- %
  Location       VARCHAR(100) NOT NULL,          -- free text location label
  City           VARCHAR(80)  NOT NULL,
  Country        VARCHAR(80)  NOT NULL
) ENGINE=InnoDB;

-- ===== M:N Powers (SolarPanel M --- N Battery) =====
CREATE TABLE Powers (
  Panel_ID       INT NOT NULL,
  Battery_ID     INT NOT NULL,
  PRIMARY KEY (Panel_ID, Battery_ID),
  CONSTRAINT fk_powers_panel
    FOREIGN KEY (Panel_ID)  REFERENCES SolarPanel(Panel_ID)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_powers_battery
    FOREIGN KEY (Battery_ID) REFERENCES Battery(Battery_ID)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ===== CHARGE / DISCHARGE EVENT (User 1---N, Battery 1---N) =====
CREATE TABLE ChargeDischargeEvent (
  Event_ID       BIGINT AUTO_INCREMENT PRIMARY KEY,
  Battery_ID     INT NOT NULL,
  User_ID        INT NOT NULL,
  Timestamp      DATETIME NOT NULL,
  Amount         DECIMAL(10,3) NOT NULL,         -- kWh (charge +ve, discharge -ve) OR use Type below
  Type           ENUM('CHARGE','DISCHARGE') NOT NULL,
  CONSTRAINT fk_cde_battery
    FOREIGN KEY (Battery_ID) REFERENCES Battery(Battery_ID)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_cde_user
    FOREIGN KEY (User_ID)    REFERENCES UserAccount(User_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  KEY idx_cde_batt_ts (Battery_ID, Timestamp),
  KEY idx_cde_user_ts (User_ID, Timestamp)
) ENGINE=InnoDB;

USE bms;

-- Users (with supervisor tree)
INSERT INTO UserAccount (FirstName, LastName, Email, Role, Supervisor_ID) VALUES
('Asha','Menon','asha.menon@example.com','ADMIN',NULL),
('Ravi','Kumar','ravi.kumar@example.com','TECH',1),
('Neha','Singh','neha.singh@example.com','OPERATOR',2),
('Imran','Ali','imran.ali@example.com','VIEWER',2);

-- Batteries
INSERT INTO Battery (Chemistry, Voltage, Capacity, Status, BatteryHealth) VALUES
('LFP',  320.00, 200.00, 'IN_SERVICE', 98.5),
('NMC',  360.00, 180.00, 'IN_SERVICE', 96.2),
('NCA',  400.00, 220.00, 'MAINTENANCE', 92.0);

-- Load devices
INSERT INTO LoadDevice (Battery_ID, Type, PowerRating, Status) VALUES
(1,'Inverter', 5000.00,'ON'),
(1,'Motor',    2500.00,'OFF'),
(2,'Router',    100.00,'ON'),
(3,'HVAC',     3500.00,'OFF');

-- Solar panels
INSERT INTO SolarPanel (Wattage, Efficiency, Location, City, Country) VALUES
(450, 20.5, 'Roof-A String-1','Bengaluru','India'),
(450, 20.5, 'Roof-A String-2','Bengaluru','India'),
(550, 21.2, 'Carport-South','Bengaluru','India');

-- Panel↔Battery mapping (Powers)
INSERT INTO Powers (Panel_ID, Battery_ID) VALUES
(1,1),(2,1),(3,2);

-- Sensor readings (mix set)
INSERT INTO SensorReading (Battery_ID, Timestamp, Voltage, Current, Temperature) VALUES
(1,'2025-09-01 10:00:00',319.8,  45.2,  38.5),
(1,'2025-09-01 10:05:00',320.1,  47.0,  39.4),
(1,'2025-09-01 10:10:00',321.0,  46.1,  41.2),
(2,'2025-09-01 10:00:00',359.5, -20.4,  36.9),
(2,'2025-09-01 10:08:00',360.0, -22.1,  37.6),
(3,'2025-09-01 10:00:00',399.2,  10.0,  42.1);

-- Alerts
INSERT INTO SystemAlert (Battery_ID, Severity, Description, Timestamp) VALUES
(1,'WARN','Temperature high','2025-09-01 10:12:00'),
(1,'CRITICAL','Overcurrent event','2025-09-01 10:13:20'),
(2,'INFO','Minor imbalance','2025-09-01 10:09:10');

-- Charge / Discharge events (operator performs)
INSERT INTO ChargeDischargeEvent (Battery_ID, User_ID, Timestamp, Amount, Type) VALUES
(1,3,'2025-09-01 18:00:00', 12.500,'CHARGE'),
(1,3,'2025-09-02 08:10:00', -4.200,'DISCHARGE'),
(2,2,'2025-09-02 19:30:00', 10.750,'CHARGE'),
(2,3,'2025-09-03 07:50:00', -3.000,'DISCHARGE'),
(3,2,'2025-09-03 09:00:00',  8.250,'CHARGE');

DELIMITER $$

CREATE TRIGGER trg_high_temp_alert
AFTER INSERT ON SensorReading
FOR EACH ROW
BEGIN
    IF NEW.Temperature > 45 THEN
        INSERT INTO SystemAlert (Battery_ID, Severity, Description, Timestamp)
        VALUES (NEW.Battery_ID, 'CRITICAL',
                CONCAT('High temperature detected: ', NEW.Temperature, '°C'),
                NOW());
    END IF;
END $$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE sp_log_event (
    IN p_Battery_ID INT,
    IN p_User_ID INT,
    IN p_Type ENUM('CHARGE','DISCHARGE'),
    IN p_Amount DECIMAL(10,3)
)
BEGIN
    INSERT INTO ChargeDischargeEvent (Battery_ID, User_ID, Type, Amount, Timestamp)
    VALUES (p_Battery_ID, p_User_ID, p_Type, p_Amount, NOW());
END $$

DELIMITER ;

DELIMITER $$

CREATE FUNCTION fn_avg_temp(p_Battery_ID INT)
RETURNS DECIMAL(6,2)
DETERMINISTIC
BEGIN
    DECLARE avgTemp DECIMAL(6,2);
    SELECT AVG(Temperature) INTO avgTemp
    FROM SensorReading
    WHERE Battery_ID = p_Battery_ID;
    RETURN avgTemp;
END $$

DELIMITER ;

