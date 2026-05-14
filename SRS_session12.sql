-- 1. KHOI TAO DATABASE
CREATE DATABASE IF NOT EXISTS social_network;
USE social_network;

-- 2. TAO BANG VA THEM DU LIEU MAU NGAY SAU KHI TAO (3.1 -> 3.5)

-- Bảng Users (3.1)
CREATE TABLE IF NOT EXISTS users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
INSERT INTO users (username, password, email) VALUES 
('tan_duy', 'hashed_pass_1', 'duy@example.com'),
('nguyen_a', 'hashed_pass_2', 'a@example.com'),
('tran_b', 'hashed_pass_3',   'b@example.com');

-- Bảng Posts (3.2)
CREATE TABLE IF NOT EXISTS posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);
INSERT INTO posts (user_id, content) VALUES 
(1, 'Chào mừng đến với mạng xã hội của Duy!'),
(2, 'Hôm nay trời đẹp quá, đi học SQL thôi.');

-- Bảng Comments (3.3)
CREATE TABLE IF NOT EXISTS comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);
INSERT INTO comments (post_id, user_id, content) VALUES 
(1, 2, 'Bài viết rất hữu ích Duy ơi!'),
(2, 1, 'Đồng ý với bạn A nhé.');

-- Bảng Friends (3.4)
CREATE TABLE IF NOT EXISTS friends (
    user_id INT,
    friend_id INT,
    status VARCHAR(20) CHECK (status IN ('pending', 'accepted')),
    PRIMARY KEY (user_id, friend_id),
    CHECK (user_id != friend_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES users(user_id) ON DELETE CASCADE
);
INSERT INTO friends (user_id, friend_id, status) VALUES 
(1, 2, 'accepted'), 
(2, 3, 'accepted') ,
(1, 3, 'pending');

-- Bảng Likes (3.5)
CREATE TABLE IF NOT EXISTS likes (
    user_id INT,
    post_id INT,
    PRIMARY KEY (user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);
INSERT INTO likes (user_id, post_id) VALUES (2, 1), (3, 1), (1, 2);

-- 3. TOI UU HOA VA BAO MAT (REQ-06, REQ-01, REQ-02)

-- REQ-06: Index cho Newsfeed
CREATE   INDEX idx_post_created_at ON posts(created_at);

-- REQ-01: View hồ sơ an toàn (không password)
CREATE VIEW vw_UserInfo AS
SELECT user_id, username, email, created_at FROM users;

-- REQ-02: View thống kê tương tác
CREATE VIEW vw_PostStatistics AS
SELECT 
    p.post_id, p.content, u.username AS author_name,
    COUNT(DISTINCT l.user_id) AS total_likes,
    COUNT(DISTINCT c.comment_id)    AS total_comments
FROM posts p
JOIN users u ON p.user_id = u.user_id
LEFT JOIN likes l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
GROUP BY p.post_id;

-- 4. DINH NGHIA THU TUC LUU TRU (REQ-03 -> REQ-05)

-- REQ-03: Thủ tục Đăng ký
DELIMITER //
CREATE PROCEDURE sp_RegisterUser(IN p_user VARCHAR(50), IN p_pass VARCHAR(255), IN p_mail VARCHAR(100))
BEGIN
    IF EXISTS (SELECT 1 FROM users WHERE email = p_mail) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO users   (username, password, email) VALUES (p_user, p_pass, p_mail);
    END IF;
END //

-- REQ-04: Thủ tục Đăng bài
CREATE PROCEDURE sp_CreatePost(IN p_uid INT, IN p_con TEXT, OUT p_pid INT)
BEGIN
    INSERT INTO posts (user_id, content) VALUES (p_uid, p_con);
    SET p_pid = LAST_INSERT_ID();
END //

-- REQ-05: Thủ tục Lấy bạn bè phân trang
CREATE PROCEDURE sp_GetFriendsPaged(IN p_uid INT, IN p_lim INT, IN p_off INT)
BEGIN
    SELECT u.username, u.email
    FROM friends f
    JOIN users u ON f.friend_id = u.user_id
    WHERE f.user_id = p_uid AND f.status = 'accepted'
    LIMIT p_lim OFFSET p_off;
END //
DELIMITER ;

-- 5. GOI THU TUC VA TRUY VAN KIEM TRA (EXECUTION)

-- Gọi REQ-03: Đăng ký user mới
CALL sp_RegisterUser('nguyen_van_c', 'secure_pass_99', 'vanc@example.com');



-- Gọi REQ-04: Đăng bài và lấy ID bài viết vừa tạo
CALL sp_CreatePost(1, 'Nội dung bài viết mới từ thủ tục', @new_post_id);
SELECT @new_post_id AS LastCreatedPostID;

-- Gọi REQ-05: Lấy danh sách bạn bè của Duy (user_id=1), lấy 2 người đầu tiên
CALL sp_GetFriendsPaged(1, 2, 0)  ;

-- Kiểm tra View thống kê
SELECT *   FROM vw_PostStatistics;

-- Kiểm tra View bảo mật
SELECT * FROM vw_UserInfo;