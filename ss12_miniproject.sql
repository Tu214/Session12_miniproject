CREATE DATABASE session12_csdl;
USE session12_csdl;

-- REQ-07: Xóa dữ liệu phân tầng (Cascade Delete)
-- 1. Bảng Người dùng
CREATE TABLE Users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 2. Bảng Bài viết
CREATE TABLE Posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    content TEXT NOT NULL,
    email VARCHAR(100),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    -- Thêm ON DELETE CASCADE: Xóa User là bài viết đi luôn
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

-- 3. Bảng Bình luận
CREATE TABLE Comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    -- Thêm ON DELETE CASCADE: Xóa Post hoặc User là bình luận biến mất
    FOREIGN KEY (post_id) REFERENCES Posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

-- 4. Bảng Mối quan hệ bạn bè
CREATE TABLE Friends (
    user_id INT,          
    friend_id INT,
    status VARCHAR(20) CHECK (status IN ('pending', 'accepted')),
    PRIMARY KEY (user_id, friend_id),
    CONSTRAINT chk_not_self CHECK (user_id <> friend_id),
    -- Thêm ON DELETE CASCADE: Một trong hai người xóa tài khoản là quan hệ bạn bè biến mất
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

-- 5. Bảng Lượt thích
CREATE TABLE Likes (
    user_id INT,
    post_id INT,
    PRIMARY KEY (user_id, post_id),
    -- Thêm ON DELETE CASCADE: Xóa User hoặc Post là lượt Like biến mất
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES Posts(post_id) ON DELETE CASCADE
);


INSERT INTO Users (username, password, email) VALUES
('nguyenvana', 'pass123', 'ana@gmail.com'),
('tranbib', 'pass456', 'bib@gmail.com'),
('lethic', 'pass789', 'chic@gmail.com'),
('phamvand', 'pass101', 'dund@gmail.com');

INSERT INTO Posts (user_id, content, email) VALUES
(1, 'Hôm nay trời đẹp quá!', 'post1@example.com'),
(1, 'Đang học SQL tại Rikkeisoft', 'post2@example.com'),
(2, 'Cần tìm đồng đội học nhóm', 'post3@example.com'),
(3, 'Mọi người ăn trưa chưa?', 'post4@example.com');

INSERT INTO Comments (post_id, user_id, content) VALUES
(1, 2, 'Đúng vậy, nắng rất đẹp!'),
(1, 3, 'Ước gì được đi chơi.'),
(3, 1, 'Cho mình tham gia với nhé!'),
(2, 4, 'Cố lên bạn ơi!');

INSERT INTO Friends (user_id, friend_id, status) VALUES
(1, 2, 'accepted'), -- A và B là bạn
(1, 3, 'pending'),  -- A gửi lời mời cho C
(2, 3, 'accepted'), -- B và C là bạn
(4, 1, 'pending');  -- D gửi lời mời cho A

INSERT INTO Likes (user_id, post_id) VALUES
(1, 3), -- A thích bài của B
(2, 1), -- B thích bài của A
(3, 1), -- C thích bài của A
(4, 2); -- D thích bài của A

-- REQ-01: Hiển thị hồ sơ người dùng an toàn
CREATE VIEW vw_UserInfo AS
SELECT 
    user_id, 
    username, 
    email, 
    created_at
FROM 
    Users;
SELECT * FROM vw_UserInfo;

-- REQ-02: Báo cáo tương tác bài viết
CREATE VIEW vw_PostStatistics AS
SELECT 
    p.post_id,
    p.content AS post_content,
    u.username AS author_name,
    COUNT(DISTINCT l.user_id) AS total_likes,
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM 
    Posts p
JOIN 
    Users u ON p.user_id = u.user_id
LEFT JOIN 
    Likes l ON p.post_id = l.post_id
LEFT JOIN 
    Comments c ON p.post_id = c.post_id
GROUP BY 
    p.post_id, p.content, u.username;
SELECT * FROM vw_PostStatistics;

-- REQ-03: Đăng ký người dùng mới (sp_AddUser)
DELIMITER //

CREATE PROCEDURE sp_AddUser(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    IF EXISTS (SELECT 1 FROM Users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO Users (username, password, email)
        VALUES (p_username, p_password, p_email);
        SELECT 'Đăng ký người dùng thành công' AS Message;
    END IF;
END //
DELIMITER ;
CALL sp_AddUser('nguyenvana', 'pass123', 'ana@gmail.com');
CALL sp_AddUser('phungthanhd', 'caobang123', 'dphung@gmail.com');

-- REQ-04: Đăng bài viết mới 
DELIMITER //
CREATE PROCEDURE sp_CreatePost(
    IN p_user_id INT,
    IN p_content TEXT,
    IN p_email VARCHAR(100) 
)
BEGIN
    INSERT INTO Posts (user_id, content, email)
    VALUES (p_user_id, p_content, p_email);
    
    SELECT LAST_INSERT_ID() AS new_post_id;
END //

DELIMITER ;
CALL sp_CreatePost(1, 'Nội dung bài viết', 'email_bai_viet@gmail.com');

-- REQ-05: Lấy danh sách bạn bè phân trang 

DELIMITER //

CREATE PROCEDURE sp_GetFriendListPaginated(
    IN p_user_id INT,  
    IN p_limit INT,    
    IN p_offset INT    
)
BEGIN

    SELECT u.username, u.email
    FROM Users u
    JOIN Friends f ON u.user_id = f.friend_id 
    WHERE f.user_id = p_user_id AND f.status = 'accepted'

    UNION 

    SELECT u.username, u.email
    FROM Users u
    JOIN Friends f ON u.user_id = f.user_id  
    WHERE f.friend_id = p_user_id AND f.status = 'accepted' 

    ORDER BY username ASC
    LIMIT p_limit OFFSET p_offset;
    
END //
DELIMITER ;

CALL sp_GetFriendListPaginated(1, 2, 0);

-- REQ-06: Tối ưu hóa Newsfeed
CREATE INDEX idx_post_created_at ON Posts(created_at);

