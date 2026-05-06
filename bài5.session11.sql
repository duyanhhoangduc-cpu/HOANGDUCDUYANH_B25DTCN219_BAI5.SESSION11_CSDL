CREATE DATABASE bai5session11;
USE bai5session11;

DELIMITER //

CREATE PROCEDURE FindAvailableBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT bed_id INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id AND status = 'Available'
    LIMIT 1;
END //

CREATE PROCEDURE TransferBed(
    IN p_patient_id INT,
    IN p_dept_id INT,
    OUT p_new_bed_id INT,
    OUT p_message VARCHAR(200)
)
BEGIN
    DECLARE v_status VARCHAR(50);
    DECLARE v_old_bed INT;
    DECLARE v_dept_name VARCHAR(100);
    DECLARE v_check INT;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_check FROM Departments WHERE dept_id = p_dept_id;

    IF v_check = 0 THEN
        SET p_message = 'Từ chối: Khoa không tồn tại';
        SET p_new_bed_id = NULL;
        ROLLBACK;

    ELSE
        SELECT status, bed_id INTO v_status, v_old_bed
        FROM Patients
        WHERE patient_id = p_patient_id;

        IF v_status = 'Completed' THEN
            SET p_message = 'Từ chối: Bệnh nhân đã xuất viện';
            SET p_new_bed_id = NULL;
            ROLLBACK;

        ELSE
            CALL FindAvailableBed(p_dept_id, p_new_bed_id);

            IF p_new_bed_id IS NULL THEN
                SELECT dept_name INTO v_dept_name FROM Departments WHERE dept_id = p_dept_id;
                SET p_message = CONCAT('Từ chối: Khoa ', v_dept_name, ' đã hết giường');
                ROLLBACK;

            ELSE
                UPDATE Beds SET status = 'Available' WHERE bed_id = v_old_bed;

                UPDATE Beds SET status = 'Occupied' WHERE bed_id = p_new_bed_id;

                UPDATE Patients
                SET bed_id = p_new_bed_id,
                    dept_id = p_dept_id
                WHERE patient_id = p_patient_id;

                SET p_message = 'Chuyển giường thành công';
                COMMIT;
            END IF;
        END IF;
    END IF;

END //

DELIMITER ;

CALL TransferBed(1, 2, @danh, @mai);
SELECT @danh, @mai;

CALL TransferBed(1, 99, @danh, @mai);
SELECT @danh, @mai;

CALL TransferBed(2, 2, @danh, @mai);
SELECT @danh, @mai;

CALL TransferBed(999, 1, @danh, @mai);
SELECT @danh, @mai;

-- Phân tích:
-- dùng procedure phụ FindAvailableBed để tìm giường trống, master TransferBed điều phối toàn bộ
-- dùng transaction để tránh đụng độ khi nhiều người thao tác cùng lúc
-- kiểm tra khoa tồn tại, bệnh nhân đã xuất viện, và tình trạng hết giường trước khi update
-- nếu có lỗi thì rollback giữ nguyên dữ liệu, nếu thành công thì commit đảm bảo toàn vẹn