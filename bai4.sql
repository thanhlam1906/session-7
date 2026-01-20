drop table if exists order_detail;
drop table if exists orders;
drop table if exists product;
drop table if exists customer;

create table customer (
    customer_id serial primary key,
    full_name varchar(100),
    region varchar(50)
);
create table product (
    product_id serial primary key,
    name varchar(100),
    price decimal(10,2),
    category varchar(50)
);

create table orders (
    order_id serial primary key,
    customer_id int references customer(customer_id),
    total_amount decimal(10,2),
    order_date date,
    status varchar(20)
);

create table order_detail (
    order_id int references orders(order_id),
    product_id int references product(product_id),
    quantity int,
    primary key (order_id, product_id)
);

insert into customer (full_name, region) values
('nguyễn văn a', 'north'),
('trần thị b', 'south'),
('lê văn c', 'east');

insert into product (name, price, category) values
('laptop dell', 1500.00, 'electronics'),
('chuột logitech', 20.00, 'electronics'),
('áo thun', 15.00, 'clothing'),
('giày nike', 100.00, 'clothing'),
('kem dưỡng da', 50.00, 'beauty');

insert into orders (customer_id, total_amount, order_date, status) values
(1, 0, '2024-01-10', 'completed'),
(2, 0, '2024-01-12', 'pending');   

insert into order_detail (order_id, product_id, quantity) values
(1, 1, 1), 
(1, 2, 2);

insert into order_detail (order_id, product_id, quantity) values
(2, 4, 1)

-- tạo view
create or replace view v_revenue_by_region as
select 
    c.region,
    sum(o.total_amount) as total_revenue
from customer c
join orders o on c.customer_id = o.customer_id
group by c.region;

-- truy vấn top 3 khu vực doanh thu cao nhất
select * from v_revenue_by_region
order by total_revenue desc
limit 3

-- tạo view cho đơn hàng 'pending'
create or replace view v_pending_orders as
select order_id, customer_id, total_amount, status
from orders
where status = 'pending'
with check option;

-- thử cập nhật một đơn hàng (hợp lệ vì status vẫn là 'pending')
-- (giả sử update số tiền hoặc ngày, nhưng ở đây mình update lại chính status để test)
update v_pending_orders 
set total_amount = total_amount + 10
where order_id = (select min(order_id) from v_pending_orders);

update v_pending_orders
set status = 'shipped'
where order_id = (select min(order_id) from v_pending_orders);

-- tính trung bình doanh thu của tất cả các khu vực, sau đó lọc
create or replace view v_revenue_above_avg as
select * from v_revenue_by_region
where total_revenue > (
    select avg(total_revenue) from v_revenue_by_region
);

-- xem kết quả
select * from v_revenue_above_avg;