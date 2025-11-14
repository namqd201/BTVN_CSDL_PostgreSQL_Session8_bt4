CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price NUMERIC NOT NULL,
    discount_percent INT DEFAULT 0
);

-- Dữ liệu mẫu để kiểm tra
INSERT INTO products (name, price, discount_percent) VALUES
('Điện thoại Model A', 10000000, 10), -- Giảm 10%
('Máy tính bảng B', 15000000, 60),    -- Giảm 60% (Sẽ bị giới hạn còn 50%)
('Tai nghe C', 500000, 0);           -- Không giảm giá

-- -----------------------------------------------------------
-- BƯỚC 2: TẠO PROCEDURE/FUNCTION TÍNH GIẢM GIÁ
-- -----------------------------------------------------------

-- Sử dụng FUNCTION để trả về giá trị thông qua OUT parameter
CREATE OR REPLACE FUNCTION calculate_discount(
    p_id INT,
    OUT p_final_price NUMERIC
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_current_price NUMERIC;
    v_discount_percent INT;
    v_actual_discount_percent INT; -- Tỷ lệ giảm giá thực tế (sau khi giới hạn)
    v_discount_amount NUMERIC;
BEGIN
    -- 1. Lấy price và discount_percent của sản phẩm
    SELECT price, discount_percent
    INTO v_current_price, v_discount_percent
    FROM products
    WHERE id = p_id;

    IF v_current_price IS NULL THEN
        RAISE EXCEPTION 'Lỗi: Không tìm thấy sản phẩm có ID = %', p_id;
    END IF;

    -- c. Nếu phần trăm giảm giá > 50, giới hạn chỉ còn 50%
    v_actual_discount_percent := CASE
        WHEN v_discount_percent > 50 THEN 50
        ELSE v_discount_percent
    END;

    -- 2. Tính giá sau giảm:
    v_discount_amount := v_current_price * (v_actual_discount_percent / 100.0);
    p_final_price := v_current_price - v_discount_amount;
    
    -- 3. Cập nhật lại cột price trong bảng products thành giá sau giảm
    UPDATE products
    SET price = p_final_price
    WHERE id = p_id;
    
    -- Trả về giá cuối cùng qua tham số OUT
    RETURN p_final_price;
    
EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Lỗi hệ thống khi tính giảm giá cho sản phẩm ID %: %', p_id, SQLERRM;
END;
$$;

SELECT * FROM products WHERE id = 1;
SELECT calculate_discount(1);
SELECT * FROM products WHERE id = 1;

SELECT * FROM products WHERE id = 2;
SELECT calculate_discount(2);
SELECT * FROM products WHERE id = 2;

CALL calculate_discount(3, NULL);
SELECT price AS p_final_price FROM products WHERE id = 3;