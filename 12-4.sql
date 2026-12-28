DROP DATABASE IF EXISTS QuanLyNhanSu;
CREATE DATABASE QuanLyNhanSu;
USE QuanLyNhanSu;

CREATE TABLE departments (
    department_id INT AUTO_INCREMENT PRIMARY KEY,
    department_name VARCHAR(255) NOT NULL
);

CREATE TABLE employees (
    employee_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    hire_date DATE NOT NULL,
    department_id INT,
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
);
CREATE TABLE salaries (
    employee_id INT PRIMARY KEY,
    base_salary DECIMAL(10,2) NOT NULL,
    bonus DECIMAL(10,2) DEFAULT 0.00,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE CASCADE
);
CREATE TABLE salary_history (
    history_id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    old_salary DECIMAL(10,2),
    new_salary DECIMAL(10,2),
    change_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    reason TEXT,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE CASCADE
);
CREATE TABLE attendance (
    attendance_id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    check_in_time DATETIME NOT NULL,
    check_out_time DATETIME,
    total_hours DECIMAL(5,2),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE CASCADE
);
INSERT INTO departments (department_name) VALUES ('IT'), ('HR'), ('Sales');

INSERT INTO employees (name, email, phone, hire_date, department_id) VALUES
('Nguyen Van An', 'an.nguyen@company.com', '0901112222', '2024-01-15', 1),
('Le Thi Binh', 'binh.le@company.com', '0903334444', '2024-03-10', 2);

INSERT INTO salaries (employee_id, base_salary, bonus) VALUES
(1, 15000.00, 1000.00),
(2, 12000.00, 500.00);
DELIMITER //
CREATE TRIGGER before_insert_employee_email
BEFORE INSERT ON employees
FOR EACH ROW
BEGIN
    IF NEW.email NOT LIKE '%@company.com' THEN
    IF LOCATE('@', NEW.email) > 0 THEN
            SET NEW.email = CONCAT(SUBSTRING_INDEX(NEW.email, '@', 1), '@company.com');
        ELSE
            SET NEW.email = CONCAT(NEW.email, '@company.com');
        END IF;
    END IF;
END //
CREATE TRIGGER after_insert_employee_salary
AFTER INSERT ON employees
FOR EACH ROW
BEGIN
    INSERT INTO salaries (employee_id, base_salary, bonus)
    VALUES (NEW.employee_id, 10000.00, 0.00);
END //
CREATE TRIGGER before_update_attendance_hours
BEFORE UPDATE ON attendance
FOR EACH ROW
BEGIN
    IF NEW.check_out_time IS NOT NULL THEN
     SET NEW.total_hours = ROUND(TIMESTAMPDIFF(SECOND, NEW.check_in_time, NEW.check_out_time) / 3600, 2);
    END IF;
END //

DELIMITER ;
INSERT INTO employees (name, email, phone, hire_date, department_id)
VALUES ('Tran Hoang Nam', 'nam.tran', '0905556666', '2025-02-01', 1);
INSERT INTO attendance (employee_id, check_in_time)
VALUES (3, '2025-02-02 08:00:00');
UPDATE attendance
SET check_out_time = '2025-02-02 16:30:00'
WHERE employee_id = 3 AND check_in_time = '2025-02-02 08:00:00';
SELECT * FROM employees;
SELECT * FROM salaries;
SELECT * FROM attendance;
DELIMITER //
DROP PROCEDURE IF EXISTS IncreaseSalary //
CREATE PROCEDURE IncreaseSalary(
    IN p_emp_id INT,
    IN p_new_salary DECIMAL(10,2),
    IN p_reason TEXT
)
BEGIN
    DECLARE v_old_salary DECIMAL(10,2);
    DECLARE v_emp_exists INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SELECT COUNT(*) INTO v_emp_exists
    FROM employees
    WHERE employee_id = p_emp_id
    FOR UPDATE;

    IF v_emp_exists = 0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Nhan vien khong ton tai!';
    ELSE
    SELECT base_salary INTO v_old_salary
        FROM salaries
        WHERE employee_id = p_emp_id
        FOR UPDATE;
UPDATE salaries
        SET base_salary = p_new_salary
        WHERE employee_id = p_emp_id;
INSERT INTO salary_history (employee_id, old_salary, new_salary, reason)
        VALUES (p_emp_id, v_old_salary, p_new_salary, p_reason);

        COMMIT;
    END IF;
END //
DROP PROCEDURE IF EXISTS DeleteEmployee //
CREATE PROCEDURE DeleteEmployee(
    IN p_emp_id INT
)
BEGIN
    DECLARE v_emp_exists INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SELECT COUNT(*) INTO v_emp_exists
    FROM employees
    WHERE employee_id = p_emp_id
    FOR UPDATE;

    IF v_emp_exists = 0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Nhan vien khong ton tai de xoa!';
    ELSE
     DELETE FROM salaries
        WHERE employee_id = p_emp_id;
DELETE FROM employees
        WHERE employee_id = p_emp_id;

        COMMIT;
    END IF;
END //

DELIMITER ;
CALL IncreaseSalary(1, 18000.00, 'Tang luong dinh ky nam 2026');
SELECT * FROM salaries WHERE employee_id = 1;
SELECT * FROM salary_history WHERE employee_id = 1;
CALL DeleteEmployee(2);
SELECT * FROM employees;
SELECT * FROM salaries;