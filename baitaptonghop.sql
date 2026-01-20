-- 1. xóa bảng cũ
drop materialized view if exists mv_thong_ke_toan_truong;
drop view if exists v_sinh_vien_ca_nhan;
drop view if exists v_giang_vien;
drop view if exists v_thong_ke_lop;
drop view if exists v_bao_cao_diem;
drop table if exists bangdiem;
drop table if exists sinhvien;
drop table if exists lophoc;
drop table if exists monhoc;

-- 2. tạo bảng
create table lophoc (
    id serial primary key,
    ma_lop varchar(20) unique,
    ten_lop varchar(100),
    khoa_id integer
);

create table monhoc (
    id serial primary key,
    ma_mon varchar(20) unique,
    ten_mon varchar(100)
);

create table sinhvien (
    id serial primary key,
    ma_sv varchar(20) unique,
    ho_ten varchar(100) not null,
    email varchar(150) not null,
    gioi_tinh varchar(10),
    que_quan varchar(100),
    ngay_sinh date,
    lop_id integer, -- chưa tạo khóa ngoại cứng để insert nhanh hơn
    created_at timestamp default now()
);

create table bangdiem (
    id serial primary key,
    sinh_vien_id integer,
    mon_hoc_id integer,
    diem_so decimal(4,2),
    hoc_ky varchar(10),
    created_at timestamp default now()
);

-- 3. sinh dữ liệu giả (data seeding)
-- tạo 500 lớp
insert into lophoc (ma_lop, ten_lop, khoa_id)
select 'lop_' || i, 'lớp công nghệ ' || i, (random() * 10)::int
from generate_series(1, 500) as i;

-- tạo 200 môn
insert into monhoc (ma_mon, ten_mon)
select 'mh_' || i, 'môn học ' || i
from generate_series(1, 200) as i;

-- tạo 3.000.000 sinh viên (bước này nặng nhất)
insert into sinhvien (ma_sv, ho_ten, email, gioi_tinh, que_quan, ngay_sinh, lop_id)
select 
    'sv_' || i, 
    'nguyễn văn ' || (array['a','b','c','d','e'])[floor(random()*5+1)],
    'user_' || i || '@techmaster.edu.vn', -- email unique giả định
    case when random() > 0.5 then 'nam' else 'nu' end,
    (array['hanoi', 'saigon', 'danang', 'hue', 'haiphong'])[floor(random()*5+1)],
    current_date - (floor(random() * 8000)::int),
    (floor(random() * 500) + 1)::int
from generate_series(1, 3000000) as i;

-- tạo 15.000.000 điểm (mỗi sv khoảng 5 điểm)
insert into bangdiem (sinh_vien_id, mon_hoc_id, diem_so, hoc_ky)
select 
    (floor(random() * 3000000) + 1)::int,
    (floor(random() * 200) + 1)::int,
    (random() * 10)::decimal(4,2),
    '2023-1'
from generate_series(1, 15000000) as i;

-- kiểm tra query cost khi chưa có index
explain analyze 
select * from sinhvien where email = 'user_1500000@techmaster.edu.vn';
-- a. index cho email (tìm kiếm nhanh)
create index idx_sinhvien_email on sinhvien(email);

-- b. index cho khóa ngoại lop_id (để join với bảng lophoc nhanh)
create index idx_sinhvien_lopid on sinhvien(lop_id);

-- c. index cho que_quan (để lọc báo cáo)
create index idx_sinhvien_quequan on sinhvien(que_quan);

-- d. index composite (kết hợp giới tính và quê quán)
-- giúp query kiểu: where que_quan='hanoi' and gioi_tinh='nam' cực nhanh
create index idx_sinhvien_quequan_gioitinh on sinhvien(que_quan, gioi_tinh);

explain analyze 
select * from sinhvien where email = 'user_1500000@techmaster.edu.vn';

create or replace view v_bao_cao_diem as
select 
    sv.ma_sv,
    sv.ho_ten,
    sv.email,
    sv.que_quan, -- thêm cột này để dùng cho mv sau này
    sv.gioi_tinh, -- thêm cột này để dùng cho mv sau này
    l.ten_lop,
    count(bd.id) as so_mon_hoc,
    avg(bd.diem_so) as diem_trung_binh
from sinhvien sv
join lophoc l on sv.lop_id = l.id
join bangdiem bd on sv.id = bd.sinh_vien_id
group by sv.id, sv.ma_sv, sv.ho_ten, sv.email, sv.que_quan, sv.gioi_tinh, l.ten_lop;

create or replace view v_thong_ke_lop as
select 
    l.ten_lop,
    count(distinct sv.id) as si_so,
    avg(bd.diem_so) as diem_tb_lop,
    case 
        when avg(bd.diem_so) >= 8 then 'giỏi'
        when avg(bd.diem_so) >= 5 then 'khá'
        else 'yếu'
    end as phan_loai
from lophoc l
join sinhvien sv on l.id = sv.lop_id
join bangdiem bd on sv.id = bd.sinh_vien_id
group by l.id, l.ten_lop;

create materialized view mv_thong_ke_toan_truong as
select 
    que_quan,
    gioi_tinh,
    count(*) as so_luong_sv,
    avg(diem_trung_binh) as diem_tb_tinh
from v_bao_cao_diem
group by que_quan, gioi_tinh;

create or replace view v_sinh_vien_ca_nhan as
select 
    ma_sv, ho_ten, email, ten_lop, diem_trung_binh
from v_bao_cao_diem
where email = current_user; 

create or replace view v_giang_vien as
select 
    ma_sv, 
    ho_ten, 
    ten_lop, 
    diem_trung_binh,
    -- ẩn số điện thoại/email, chỉ hiện xếp loại
    case when diem_trung_binh >= 5 then 'đạt' else 'trượt' end as ket_qua
from v_bao_cao_diem;
