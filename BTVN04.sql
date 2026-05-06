CREATE DATABASE btvn4_ss11;
USE btvn4_ss11;

-- Định nghĩa I/O:
-- IN p_patient_id (INT): Mã định danh bệnh nhân (có thể NULL)
-- IN p_phone (VARCHAR): Số điện thoại bệnh nhân (có thể NULL)
-- OUT p_total_debt (DECIMAL): Trả về số tiền nợ
-- OUT p_message (VARCHAR): Thông báo trạng thái 

-- Đề xuất giải pháp:
-- Giải pháp 1: Sử dụng IF/ELSE (Rẽ nhánh cứng): Kiểm tra xem tham số nào được truyền vào ưu tiên theo thứ tự (ví dụ ID trước, Phone sau).
-- Mỗi nhánh chạy một câu truy vấn SELECT riêng biệt

-- Giải pháp 2: Sử dụng Mệnh đề WHERE linh hoạt (Logic COALESCE/OR): Viết một câu truy vấn duy nhất dùng logic (id = p_id OR phone = p_phone).

-- So sánh:
-- Giải pháp 1 thì tận dụng tối đa index riêng lẻ trên từng cột, tốc độ truy vấn nhanh tuy nhiên code dài, lặp lại logic tính toán nợ ở nhiều nơi
-- Giải pháp 2 thì code ngắn gọn dễ bảo trì nhưng dễ gây ra lỗi "Full Table Scan" (không ăn Index) nếu không cấu hình đúng, hiệu suất giảm khi bảng lớn.
-- Vậy nên dùng giải pháp 1 vì hệ thống y tế cần độ chính xác và tốc độ cao nhất.

-- dữ liệu mẫu
CREATE TABLE Patients (
    id INT PRIMARY KEY,
    name VARCHAR(100),
    phone VARCHAR(15) UNIQUE,
    total_debt DECIMAL(15,2) DEFAULT 0
);

INSERT INTO Patients VALUES 
(1, 'Nguyen Van A', '0901234567', 500000),
(2, 'Tran Thi B', '0988888888', 0);


-- Triển khai code
DELIMITER //

CREATE PROCEDURE GetPatientDebt(
    IN p_id INT,
    IN p_phone VARCHAR(15),
    OUT p_total_debt DECIMAL(15,2),
    OUT p_message VARCHAR(255)
)
BEGIN
    -- 1. Chặn kịch bản bỏ trống cả 2 thông tin
    IF p_id IS NULL AND p_phone IS NULL THEN
        SET p_total_debt = 0;
        SET p_message = 'Lỗi: Vui lòng nhập Mã bệnh nhân hoặc Số điện thoại để tra cứu.';
    
    ELSE
        -- 2. Thực hiện truy vấn (Ưu tiên ID trước)
        SELECT total_debt INTO p_total_debt
        FROM Patients
        WHERE (p_id IS NOT NULL AND id = p_id)
           OR (p_id IS NULL AND p_phone IS NOT NULL AND phone = p_phone)
        LIMIT 1;

        -- 3. Kiểm tra nếu tìm thấy dữ liệu
        IF p_total_debt IS NOT NULL THEN
            SET p_message = 'Thành công: Đã tìm thấy thông tin nợ.';
        ELSE
            SET p_total_debt = 0;
            SET p_message = 'Thông báo: Không tìm thấy bệnh nhân trong hệ thống.';
        END IF;
    END IF;
END //

DELIMITER ;

-- Nghiệm thu

-- 1 Chỉ truyền ID
CALL GetPatientDebt(1, NULL, @debt, @msg);
SELECT @debt, @msg;

-- 2 Chỉ truyền Phone
CALL GetPatientDebt(NULL, '0901234567', @debt, @msg);
SELECT @debt, @msg;

-- 3 Truyền NULL cả 2 (Kịch bản Tiếp tân lười)
CALL GetPatientDebt(NULL, NULL, @debt, @msg);
SELECT @debt, @msg;

-- 4 Truyền dữ liệu không tồn tại
CALL GetPatientDebt(999, '0000000000', @debt, @msg);
SELECT @debt, @msg;