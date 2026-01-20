-- xóa bảng cũ để tránh lỗi
drop table if exists orders;
drop table if exists products;
drop table if exists customers;

-- kích hoạt extension để hỗ trợ index gist cho kiểu số (cho yêu cầu số 4)
create extension if not exists btree_gist;

-- 1. bảng customers
create table customers (
    customer_id serial primary key,
    full_name varchar(100),
    email varchar(100) unique,
    city varchar(50)
);

-- 2. bảng products (lưu ý cột category là mảng text[])
create table products (
    product_id serial primary key,
    product_name varchar(100),
    category text[], 
    price numeric(10,2)
);

-- 3. bảng orders
create table orders (
    order_id serial primary key,
    customer_id int references customers(customer_id),
    product_id int references products(product_id),
    order_date date,
    quantity int
);

-- thêm 5 khách hàng
insert into customers (full_name, email, city) values
('nguyễn văn a', 'a@example.com', 'hanoi'),
('trần thị b', 'b@example.com', 'saigon'),
('lê văn c', 'c@gmail.com', 'danang'),
('phạm thị d', 'd@yahoo.com', 'hanoi'),
('hoàng văn e', 'e@outlook.com', 'hue');

-- thêm 5 sản phẩm (có dùng mảng cho category)
insert into products (product_name, category, price) values
('iphone 15', array['electronics', 'phone'], 1200.00),
('macbook pro', array['electronics', 'laptop'], 2000.00),
('áo thun nike', array['fashion', 'clothing'], 50.00),
('giày adidas', array['fashion', 'shoes'], 100.00),
('tủ lạnh samsung', array['home', 'electronics'], 800.00);

-- thêm 10 đơn hàng
insert into orders (customer_id, product_id, order_date, quantity) values
(1, 1, '2023-12-01', 1),
(1, 3, '2023-12-05', 2),
(2, 2, '2023-12-10', 1),
(3, 1, '2023-12-11', 1),
(4, 5, '2023-12-12', 1),
(5, 4, '2023-12-15', 2),
(1, 2, '2024-01-01', 1),
(2, 5, '2024-01-02', 1),
(3, 3, '2024-01-05', 5),
(4, 1, '2024-01-10', 1);

-- tạo index
create index idx_customer_email on customers(email);

-- so sánh hiệu suất (tìm khách hàng cụ thể)
explain analyze select * from customers where email = 'a@example.com';
-- tạo index hash
create index idx_customer_city on customers using hash(city);

-- so sánh hiệu suất (lọc theo thành phố)
explain analyze select * from customers where city = 'hanoi';
-- tạo index gin
create index idx_product_category on products using gin(category);

-- so sánh hiệu suất (tìm sản phẩm có chứa 'electronics')
explain analyze select * from products where category @> array['electronics'];
-- tạo index gist
create index idx_product_price on products using gist(price);

-- so sánh hiệu suất (tìm trong khoảng giá 500-1000)
explain analyze select * from products where price <@ numrange(500, 1000);
-- hoặc:
explain analyze select * from products where price between 500 and 1000;
-- tạo view
create or replace view v_customer_city as
select customer_id, full_name, city 
from customers;

-- thử cập nhật qua view (đổi khách 1 từ hanoi -> saigon)
update v_customer_city
set city = 'saigon'
where customer_id = 1;

-- kiểm tra lại bảng gốc xem dữ liệu đã thay đổi chưa
select * from customers where customer_id = 1;
create or replace view v_revenue_product as
select 
    p.product_name,
    sum(o.quantity * p.price) as total_revenue
from products p
join orders o on p.product_id = o.product_id
group by p.product_id, p.product_name;

-- chạy thử
select * from v_revenue_product;