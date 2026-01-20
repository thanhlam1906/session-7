create table book (
	book_id serial primary key,
	title varchar(255),
	author varchar(100),
	genre varchar(50),
	price decimal(10,2),
	description text,
	created_at timestamp default current_timestamp
)
--Tạo các chỉ mục phù hợp để tối ưu truy vấn sau:
	select * from book where author ilike '%Rowling%'
	create index idx_book_author on book(author) 

	select * from book where genre = 'Fantasy'
	create index idx_book_genre on book(genre)
--So sánh thời gian truy vấn trước và sau khi tạo Index (dùng EXPLAIN ANALYZE)
	explain analyze select * from book where author ilike '%Rowling%'
	explain analyze select * from book where genre = 'Fantasy'

--Thử nghiệm các loại chỉ mục khác nhau:
	--B-tree cho genre	
	
	--GIN cho title hoặc description (phục vụ tìm kiếm full-text)
	-- Tạo index GIN trên vector văn bản
	CREATE INDEX idx_book_desc_gin ON book USING GIN (to_tsvector('english', description));

-- Truy vấn thử nghiệm
	EXPLAIN ANALYZE 
	SELECT * FROM book 
	WHERE to_tsvector('english', description) @@ to_tsquery('english', 'magic');
--Tạo một Clustered Index (sử dụng lệnh CLUSTER) trên bảng book theo cột genre và kiểm tra sự khác biệt trong hiệu suất
	-- Lệnh này sẽ khóa bảng (Exclusive Lock) và sắp xếp lại dữ liệu vật lý
	CLUSTER book USING idx_book_genre;

	-- Sau khi Cluster, nên chạy ANALYZE để cập nhật thống kê cho hệ thống
	ANALYZE book;
--Viết báo cáo ngắn (5-7 dòng) giải thích:
	--Loại chỉ mục nào hiệu quả nhất cho từng loại truy vấn?
	--Khi nào Hash index không được khuyến khích trong PostgreSQL?	

	----Lựa chọn chỉ mục: B-Tree là hiệu quả nhất cho các truy vấn so sánh bằng (=) hoặc phạm vi (<, >), 
	--ví dụ như cột genre. Ngược lại, với các truy vấn tìm kiếm văn bản chứa ký tự đại diện (ILIKE '%...') 
	--hoặc Full-text search, GIN Index (kết hợp extension pg_trgm) vượt trội hơn hẳn nhờ khả năng lập chỉ mục các thành phần nội dung thay vì toàn bộ chuỗi.

	--Hạn chế Hash Index: Hash index không được khuyến khích khi ứng dụng cần thực hiện truy vấn theo phạm vi (Range),
	--tìm kiếm mẫu (LIKE) hoặc sắp xếp (ORDER BY). Loại chỉ mục này chỉ hỗ trợ duy nhất toán tử bằng (=) và kém linh hoạt hơn B-Tree trong đa số các trường hợp thực tế.