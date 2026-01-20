drop view if exists v_patient_city;
drop view if exists v_doctor_stats;
drop view if exists v_top_patients;
drop table if exists appointments;
drop table if exists doctors;
drop table if exists patients;

create extension if not exists btree_gist;

create table patients (
    patient_id serial primary key,
    full_name varchar(100),
    phone varchar(20),
    city varchar(50),
    symptoms text[] -- mảng các triệu chứng
);

create table doctors (
    doctor_id serial primary key,
    full_name varchar(100),
    department varchar(50)
);

create table appointments (
    appointment_id serial primary key,
    patient_id int references patients(patient_id),
    doctor_id int references doctors(doctor_id),
    appointment_date date,
    diagnosis varchar(200),
    fee numeric(10,2)
);

insert into doctors (full_name, department) values
('bs. nguyễn văn a', 'nội khoa'),
('bs. trần thị b', 'ngoại khoa'),
('bs. lê văn c', 'tim mạch'),
('bs. phạm thị d', 'nhi khoa'),
('bs. hoàng văn e', 'da liễu');

insert into patients (full_name, phone, city, symptoms) values
('bệnh nhân 1', '0901000001', 'hanoi', array['ho', 'sốt']),
('bệnh nhân 2', '0901000002', 'saigon', array['đau đầu', 'chóng mặt']),
('bệnh nhân 3', '0901000003', 'danang', array['đau bụng', 'buồn nôn']),
('bệnh nhân 4', '0901000004', 'hanoi', array['sốt', 'phát ban']),
('bệnh nhân 5', '0901000005', 'cantho', array['đau lưng']);

insert into appointments (patient_id, doctor_id, appointment_date, diagnosis, fee) values
(1, 1, '2024-01-01', 'cảm cúm', 200.00),
(2, 3, '2024-01-02', 'tăng huyết áp', 500.00),
(3, 2, '2024-01-03', 'viêm ruột thừa', 1500.00),
(4, 5, '2024-01-04', 'dị ứng', 300.00),
(5, 2, '2024-01-05', 'thoát vị đĩa đệm', 800.00),
(1, 4, '2024-01-06', 'viêm họng', 250.00),
(2, 3, '2024-01-07', 'khám định kỳ tim', 400.00),
(3, 1, '2024-01-08', 'rối loạn tiêu hóa', 200.00),
(1, 1, '2024-01-09', 'tái khám cảm cúm', 100.00),
(4, 5, '2024-01-10', 'tái khám da liễu', 150.00);

-- a. b-tree: tìm bệnh nhân theo số điện thoại
create index idx_patient_phone on patients(phone);
-- test: explain analyze select * from patients where phone = '0901000001';

-- b. hash: tìm bệnh nhân theo city
create index idx_patient_city on patients using hash(city);
-- test: explain analyze select * from patients where city = 'hanoi';

-- c. gin: tìm theo mảng symptoms
create index idx_patient_symptoms on patients using gin(symptoms);
-- test: explain analyze select * from patients where symptoms @> array['sốt'];

-- d. gist: tìm cuộc hẹn theo khoảng phí (fee)
create index idx_appointment_fee on appointments using gist(fee);

create index idx_appointment_date on appointments(appointment_date);

cluster appointments using idx_appointment_date;

analyze appointments

create or replace view v_top_patients as
select 
    p.patient_id,
    p.full_name,
    sum(a.fee) as total_spent
from patients p
join appointments a on p.patient_id = a.patient_id
group by p.patient_id, p.full_name
order by total_spent desc
limit 3;

-- chạy thử
select * from v_top_patients;

create or replace view v_doctor_stats as
select 
    d.full_name as doctor_name,
    d.department,
    count(a.appointment_id) as total_visits
from doctors d
left join appointments a on d.doctor_id = a.doctor_id
group by d.doctor_id, d.full_name, d.department;

-- chạy thử
select * from v_doctor_stats;