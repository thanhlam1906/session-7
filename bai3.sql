-- Xóa bảng cũ nếu tồn tại
DROP TABLE IF EXISTS post_like;
DROP TABLE IF EXISTS post;

-- 1. Tạo bảng Post (Lưu bài viết, có cột tags dạng mảng)
CREATE TABLE post (
    post_id SERIAL PRIMARY KEY,
    user_id INT NOT NULL, -- Giả sử link với customer_id hoặc user hệ thống
    content TEXT,
    tags TEXT[],          -- Kiểu dữ liệu mảng (đặc trưng của PostgreSQL)
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_public BOOLEAN DEFAULT TRUE
);

-- 2. Tạo bảng Post_like (Lưu lượt like, khóa chính là cặp user_id + post_id)
CREATE TABLE post_like (
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    liked_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, post_id), -- Một user chỉ like 1 bài post 1 lần
    FOREIGN KEY (post_id) REFERENCES post(post_id) ON DELETE CASCADE
);

--Tối ưu hóa truy vấn tìm kiếm bài đăng công khai theo từ khóa:
explain analyze 
select * from post 
where is_public = true and content ilike '%du lịch%';

--Tạo Expression Index sử dụng LOWER(content) để tăng tốc tìm kiếm
-- tạo chỉ mục cho biểu thức lower(content)
create index idx_post_content_lower on post(lower(content));
--So sánh hiệu suất trước và sau khi tạo chỉ mục
 explain analyze 
select * from post 
where is_public = true and lower(content) like '%du lịch%';

--Tối ưu hóa truy vấn lọc bài đăng theo thẻ (tags):
explain analyze 
select * from post where tags @> array['travel'];

--Tạo GIN Index cho cột tags
-- tạo index gin chuyên dụng cho mảng
create index idx_post_tags_gin on post using gin (tags);
--Phân tích hiệu suất bằng EXPLAIN ANALYZE
 explain analyze 
select * from post where tags @> array['travel'];

--Tối ưu hóa truy vấn tìm bài đăng mới trong 7 ngày gần nhất:
--Tạo Partial Index cho bài viết công khai gần đây:
-- chỉ tạo index trên cột created_at cho những bài viết là public
create index idx_post_public_recent on post(created_at) where is_public = true;

--Kiểm tra hiệu suất với truy vấn:
explain analyze
select * from post
where is_public = true 
and created_at >= now() - interval '7 days';
--Phân tích chỉ mục tổng hợp (Composite Index):
--Tạo chỉ mục (user_id, created_at DESC)
-- tạo chỉ mục kép: tìm user trước, sau đó sắp xếp giảm dần theo thời gian
create index idx_post_user_time on post(user_id, created_at desc);
--Kiểm tra hiệu suất khi người dùng xem “bài đăng gần đây của bạn bè”
explain analyze
select * from post
where user_id = 10
order by created_at desc
limit 10;