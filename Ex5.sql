CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;

CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL
);

CREATE TABLE Departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

CREATE TABLE Beds (
    bed_id INT PRIMARY KEY,
    dept_id INT NOT NULL,
    patient_id INT DEFAULT NULL,
    FOREIGN KEY (dept_id) REFERENCES Departments(dept_id),
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

CREATE TABLE Patient_Records (
    patient_id INT PRIMARY KEY,
    record_status VARCHAR(20) NOT NULL,
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

INSERT INTO Patients VALUES
(1, 'Nguyen Van An'),
(2, 'Tran Thi Binh'),
(3, 'Le Hoang Cuong');

INSERT INTO Departments VALUES
(1, 'Khoa Ngoai'),
(2, 'Khoa Noi'),
(3, 'Khoa ICU');

INSERT INTO Beds VALUES
(101, 1, 1),
(102, 1, NULL),
(201, 2, NULL),
(202, 2, NULL),
(301, 3, 2);

INSERT INTO Patient_Records VALUES
(1, 'Active'),
(2, 'Completed'),
(3, 'Active');

-- =====================================================
-- PHẦN A: THIẾT KẾ KIẾN TRÚC
-- =====================================================

-- FLOW XỬ LÝ

-- Bước 1:
-- Nhận Patient_ID và Dept_ID từ y tá

-- Bước 2:
-- Kiểm tra Dept_ID có tồn tại không
-- Nếu không tồn tại -> Hủy xử lý

-- Bước 3:
-- Kiểm tra hồ sơ bệnh nhân có trạng thái Completed không
-- Nếu Completed -> Hủy giao dịch

-- Bước 4:
-- Master Procedure gọi Procedure phụ FindAvailableBed
-- để tìm giường trống

-- Bước 5:
-- Nếu không còn giường trống
-- -> Giữ nguyên giường cũ
-- -> Trả thông báo từ chối

-- Bước 6:
-- Nếu có giường trống
-- -> Giải phóng giường cũ
-- -> Gán bệnh nhân vào giường mới

-- Bước 7:
-- Trả mã giường mới và thông báo thành công

-- =====================================================
-- THIẾT KẾ GIAO TIẾP
-- =====================================================

-- Procedure Master:
-- TransferPatientBed

-- Procedure phụ:
-- FindAvailableBed

-- Dữ liệu trao đổi:
-- Procedure Master dùng biến OUT
-- để nhận Bed_ID do Procedure phụ trả về

-- IN:
-- Nhận dữ liệu đầu vào

-- OUT:
-- Trả kết quả dò giường
-- Trả thông báo trạng thái

DELIMITER //

CREATE PROCEDURE FindAvailableBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN

    SELECT bed_id
    INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id
      AND patient_id IS NULL
    LIMIT 1;

END //

DELIMITER ;

DELIMITER //

CREATE PROCEDURE TransferPatientBed(
    IN p_patient_id INT,
    IN p_new_dept_id INT,
    OUT p_new_bed_id INT,
    OUT p_message VARCHAR(200)
)
BEGIN

    DECLARE v_old_bed_id INT;
    DECLARE v_record_status VARCHAR(20);
    DECLARE v_dept_name VARCHAR(100);
    DECLARE v_dept_count INT;

    START TRANSACTION;

    SELECT COUNT(*)
    INTO v_dept_count
    FROM Departments
    WHERE dept_id = p_new_dept_id;

    IF v_dept_count = 0 THEN

        SET p_new_bed_id = NULL;
        SET p_message = 'Từ chối: Khoa không tồn tại';

        ROLLBACK;

    ELSE

        SELECT dept_name
        INTO v_dept_name
        FROM Departments
        WHERE dept_id = p_new_dept_id;

        SELECT record_status
        INTO v_record_status
        FROM Patient_Records
        WHERE patient_id = p_patient_id;

        IF v_record_status = 'Completed' THEN

            SET p_new_bed_id = NULL;
            SET p_message = 'Từ chối: Bệnh nhân đã xuất viện';

            ROLLBACK;

        ELSE

            CALL FindAvailableBed(
                p_new_dept_id,
                p_new_bed_id
            );

            IF p_new_bed_id IS NULL THEN

                SET p_message = CONCAT(
                    'Từ chối: Khoa ',
                    v_dept_name,
                    ' đã hết giường'
                );

                ROLLBACK;

            ELSE

                SELECT bed_id
                INTO v_old_bed_id
                FROM Beds
                WHERE patient_id = p_patient_id;

                UPDATE Beds
                SET patient_id = NULL
                WHERE bed_id = v_old_bed_id;

                UPDATE Beds
                SET patient_id = p_patient_id
                WHERE bed_id = p_new_bed_id;

                COMMIT;

                SET p_message = 'Chuyển giường thành công';

            END IF;

        END IF;

    END IF;

END //

DELIMITER ;

-- =====================================================
-- KIỂM THỬ 1:
-- CHUYỂN KHOA THÀNH CÔNG
-- =====================================================

CALL TransferPatientBed(
    1,
    2,
    @new_bed_id,
    @message
);

SELECT @new_bed_id, @message;

-- =====================================================
-- KIỂM THỬ 2:
-- BẪY HẾT GIƯỜNG TRỐNG
-- =====================================================

CALL TransferPatientBed(
    1,
    3,
    @new_bed_id,
    @message
);

SELECT @new_bed_id, @message;

-- =====================================================
-- KIỂM THỬ 3:
-- BẪY BỆNH NHÂN ĐÃ XUẤT VIỆN
-- =====================================================

CALL TransferPatientBed(
    2,
    2,
    @new_bed_id,
    @message
);

SELECT @new_bed_id, @message;

-- =====================================================
-- KIỂM THỬ 4:
-- DEPT_ID KHÔNG TỒN TẠI
-- =====================================================

CALL TransferPatientBed(
    1,
    999,
    @new_bed_id,
    @message
);

SELECT @new_bed_id, @message;