-- Xóa bảng cũ nếu tồn tại (để tránh lỗi khi chạy lại)
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customer;

-- Tạo bảng customer
CREATE TABLE customer (
    customer_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(15)
);

-- Tạo bảng orders (có khóa ngoại trỏ về customer)
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customer(customer_id),
    total_amount DECIMAL(10,2),
    order_date DATE
);

-- 1. Thêm khách hàng (5 người)
INSERT INTO customer (full_name, email, phone) VALUES
('Nguyễn Văn A', 'anguyen@example.com', '0901111111'),
('Trần Thị B', 'btran@example.com', '0902222222'),
('Lê Văn C', 'cle@example.com', '0903333333'),
('Phạm Thị D', 'dpham@example.com', '0904444444'),
('Hoàng Văn E', 'ehoang@example.com', '0905555555');

-- 2. Thêm đơn hàng (Liên kết với khách hàng qua customer_id 1 đến 5)
INSERT INTO orders (customer_id, total_amount, order_date) VALUES
(1, 150000.00, '2023-12-01'), -- Khách A mua
(1, 200000.00, '2023-12-05'), -- Khách A mua tiếp
(2, 500000.00, '2023-12-10'), -- Khách B mua
(3, 120000.00, '2023-12-11'), -- Khách C mua
(5, 990000.00, '2023-12-20'); -- Khách E mua
-- Lưu ý: Khách D (id=4) không mua gì để test LEFT JOIN sau này
--Tạo một View tên v_order_summary hiển thị: full_name, total_amount, order_date (ẩn thông tin email và phone)
create view  v_order_summary as
select c.full_name , o.total_amount , o.order_date
from customer c
join orders o on c.customer_id = o.customer_id
group by c.customer_id, o.total_amount, o.order_date

--Viết truy vấn để xem tất cả dữ liệu từ View

select * from v_order_summary
--Cập nhật tổng tiền đơn hàng thông qua View (gợi ý: dùng WITH CHECK OPTION nếu cần)
UPDATE v_order_summary
SET total_amount = 999.99
WHERE full_name = 'J.K. Rowling'
  AND order_date = '2025-01-01';

--Tạo một View thứ hai v_monthly_sales thống kê tổng doanh thu mỗi tháng
create view v_monthly_sales as
select 
	date_trunc('month', order_date) as month,
	sum(total_amount) as tongdoanhthu
from orders
group by month 
	
--Thử DROP View và ghi chú sự khác biệt giữa DROP VIEW và DROP MATERIALIZED VIEW trong PostgreSQL
drop view v_order_summary
DROP MATERIALIZED VIEW v_monthly_sales;

