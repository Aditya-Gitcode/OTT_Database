/* =====================================================================
   OTT STREAMING PLATFORM - SQL SOLUTION (MySQL 8.0+)
   Run the whole file: Workbench > File > Open SQL Script > Execute All
   WARNING: it drops and re-creates the database "ott_db".

   Order inside this file:
   PART 1  Tables            PART 2  Sample data
   PART 3  Views             PART 4  Functions      PART 5  Stored procedures
   PART 6 to 11  The tasks of each module, in the same order as the SRS
   PART 12 Data integrity

   Note: a "rating" column was added to content because the SRS asks for
   "sorted by rating" and "high rated content".
   ===================================================================== */


/* =====================================================================
   PART 1 : CREATE DATABASE AND TABLES
   ===================================================================== */

DROP DATABASE IF EXISTS ott_db;
CREATE DATABASE ott_db;
USE ott_db;

-- MySQL Workbench blocks UPDATE/DELETE that do not use a primary key in
-- WHERE ("safe update mode"). Some of our examples use title/name, so turn it off.
SET SQL_SAFE_UPDATES = 0;

-- ---------- 2.1 USERS ----------
CREATE TABLE users (
    user_id     INT AUTO_INCREMENT PRIMARY KEY,
    full_name   VARCHAR(100) NOT NULL,
    email       VARCHAR(150) NOT NULL UNIQUE,      -- UNIQUE = no duplicate emails
    password    VARCHAR(255) NOT NULL,             -- we store a SHA-256 hash, never the real password
    phone       VARCHAR(15)  UNIQUE,
    created_at  DATETIME     DEFAULT CURRENT_TIMESTAMP,
    status      VARCHAR(20)  DEFAULT 'ACTIVE'
);

-- ---------- 2.2 SUBSCRIPTION_PLANS ----------
CREATE TABLE subscription_plans (
    plan_id        INT AUTO_INCREMENT PRIMARY KEY,
    plan_name      VARCHAR(50)  NOT NULL UNIQUE,   -- UNIQUE = no duplicate plan names
    price          DECIMAL(8,2) NOT NULL CHECK (price > 0),
    duration_days  INT          NOT NULL CHECK (duration_days > 0),
    video_quality  VARCHAR(20)  NOT NULL
);

-- ---------- 2.3 USER_SUBSCRIPTIONS ----------
CREATE TABLE user_subscriptions (
    subscription_id  INT AUTO_INCREMENT PRIMARY KEY,
    user_id          INT  NOT NULL,
    plan_id          INT  NOT NULL,
    start_date       DATE NOT NULL,
    end_date         DATE NOT NULL,
    status           VARCHAR(20) DEFAULT 'ACTIVE',
    CHECK (end_date >= start_date),
    -- ON DELETE CASCADE : if a user is deleted, their subscriptions go too (no orphans)
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    -- no CASCADE here : a plan that is being used can NOT be deleted
    FOREIGN KEY (plan_id) REFERENCES subscription_plans(plan_id)
);

-- ---------- 2.4 CONTENT ----------
CREATE TABLE content (
    content_id        INT AUTO_INCREMENT PRIMARY KEY,
    title             VARCHAR(200) NOT NULL,
    description       TEXT,
    release_year      INT,
    content_type      VARCHAR(20)  NOT NULL CHECK (content_type IN ('Movie', 'Series')),
    age_rating        VARCHAR(10),
    language          VARCHAR(50),
    duration_minutes  INT,
    created_at        DATETIME DEFAULT CURRENT_TIMESTAMP,
    rating            DECIMAL(3,1) CHECK (rating BETWEEN 0 AND 10)   -- EXTRA column (see notes at top)
);

-- ---------- 2.5 GENRES ----------
CREATE TABLE genres (
    genre_id    INT AUTO_INCREMENT PRIMARY KEY,
    genre_name  VARCHAR(50) NOT NULL UNIQUE
);

-- ---------- 2.6 CONTENT_GENRE (links content and genres) ----------
CREATE TABLE content_genre (
    content_id  INT NOT NULL,
    genre_id    INT NOT NULL,
    PRIMARY KEY (content_id, genre_id),            -- same pair cannot be added twice
    FOREIGN KEY (content_id) REFERENCES content(content_id) ON DELETE CASCADE,
    FOREIGN KEY (genre_id)   REFERENCES genres(genre_id)    ON DELETE CASCADE
);

-- ---------- 2.7 WATCH_HISTORY ----------
CREATE TABLE watch_history (
    history_id  INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    content_id  INT NOT NULL,
    watch_time  INT,                               -- minutes watched
    watched_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id)    REFERENCES users(user_id)     ON DELETE CASCADE,
    FOREIGN KEY (content_id) REFERENCES content(content_id) ON DELETE CASCADE
);

-- ---------- 2.8 PAYMENTS ----------
CREATE TABLE payments (
    payment_id       INT AUTO_INCREMENT PRIMARY KEY,
    user_id          INT NOT NULL,
    subscription_id  INT NOT NULL,
    amount           DECIMAL(8,2) NOT NULL CHECK (amount > 0),
    payment_method   VARCHAR(50)  NOT NULL,
    payment_status   VARCHAR(20)  DEFAULT 'SUCCESS',
    payment_date     DATETIME     DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id)         REFERENCES users(user_id)                     ON DELETE CASCADE,
    FOREIGN KEY (subscription_id) REFERENCES user_subscriptions(subscription_id) ON DELETE CASCADE
);


/* =====================================================================
   PART 2 : SAMPLE DATA
   ===================================================================== */

-- 15 users (passwords are hashed with SHA2)
INSERT INTO users (full_name, email, password, phone) VALUES
('Aarav Sharma',   'aarav@example.com',   SHA2('aarav@123', 256),   '9876500001'),
('Diya Patel',     'diya@example.com',    SHA2('diya@123', 256),    '9876500002'),
('Rohan Mehta',    'rohan@example.com',   SHA2('rohan@123', 256),   '9876500003'),
('Ananya Iyer',    'ananya@example.com',  SHA2('ananya@123', 256),  '9876500004'),
('Kabir Singh',    'kabir@example.com',   SHA2('kabir@123', 256),   '9876500005'),
('Meera Nair',     'meera@example.com',   SHA2('meera@123', 256),   '9876500006'),
('Arjun Reddy',    'arjun@example.com',   SHA2('arjun@123', 256),   '9876500007'),
('Isha Kapoor',    'isha@example.com',    SHA2('isha@123', 256),    '9876500008'),
('Vihaan Joshi',   'vihaan@example.com',  SHA2('vihaan@123', 256),  '9876500009'),
('Saanvi Gupta',   'saanvi@example.com',  SHA2('saanvi@123', 256),  '9876500010'),
('Aditya Verma',   'aditya@example.com',  SHA2('aditya@123', 256),  '9876500011'),
('Riya Desai',     'riya@example.com',    SHA2('riya@123', 256),    '9876500012'),
('Karan Malhotra', 'karan@example.com',   SHA2('karan@123', 256),   '9876500013'),
('Nisha Rao',      'nisha@example.com',   SHA2('nisha@123', 256),   '9876500014'),
('Yash Bhatt',     'yash@example.com',    SHA2('yash@123', 256),    '9876500015');

-- 3 subscription plans
INSERT INTO subscription_plans (plan_name, price, duration_days, video_quality) VALUES
('Basic',    149.00, 30, 'SD'),
('Standard', 299.00, 30, 'HD'),
('Premium',  499.00, 30, '4K');

-- Subscriptions. CURDATE() is used so "ACTIVE" ones are always still valid
-- (subscription_id 1 to 16 get created in this order)
INSERT INTO user_subscriptions (user_id, plan_id, start_date, end_date, status) VALUES
(1,  2, DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE'),     -- 1
(2,  2, DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE'),     -- 2
(3,  2, DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE'),     -- 3
(4,  2, DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE'),     -- 4
(5,  2, DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE'),     -- 5
(6,  2, DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE'),     -- 6
(7,  2, DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE'),     -- 7
(8,  2, DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE'),     -- 8
(9,  2, DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE'),     -- 9
(10, 2, DATE_SUB(CURDATE(), INTERVAL 60 DAY), DATE_SUB(CURDATE(), INTERVAL 30 DAY), 'EXPIRED'),    -- 10
(11, 2, DATE_SUB(CURDATE(), INTERVAL 20 DAY), DATE_ADD(CURDATE(), INTERVAL 10 DAY), 'CANCELLED'),  -- 11
(12, 1, DATE_SUB(CURDATE(), INTERVAL 5 DAY),  DATE_ADD(CURDATE(), INTERVAL 25 DAY), 'ACTIVE'),     -- 12
(13, 1, DATE_SUB(CURDATE(), INTERVAL 5 DAY),  DATE_ADD(CURDATE(), INTERVAL 25 DAY), 'ACTIVE'),     -- 13
(14, 3, DATE_SUB(CURDATE(), INTERVAL 3 DAY),  DATE_ADD(CURDATE(), INTERVAL 27 DAY), 'ACTIVE'),     -- 14
(15, 3, DATE_SUB(CURDATE(), INTERVAL 3 DAY),  DATE_ADD(CURDATE(), INTERVAL 27 DAY), 'ACTIVE'),     -- 15
(1,  1, DATE_SUB(CURDATE(), INTERVAL 70 DAY), DATE_SUB(CURDATE(), INTERVAL 40 DAY), 'EXPIRED');    -- 16 (old plan of user 1)

-- Payments (user_id, subscription_id, amount, method, status, date)
INSERT INTO payments (user_id, subscription_id, amount, payment_method, payment_status, payment_date) VALUES
(1,  1,  299.00, 'UPI',         'SUCCESS', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(2,  2,  299.00, 'Credit Card', 'SUCCESS', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(3,  3,  299.00, 'Debit Card',  'SUCCESS', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(4,  4,  299.00, 'UPI',         'SUCCESS', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(5,  5,  299.00, 'Net Banking', 'SUCCESS', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(6,  6,  299.00, 'UPI',         'SUCCESS', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(7,  7,  299.00, 'Credit Card', 'SUCCESS', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(8,  8,  299.00, 'UPI',         'SUCCESS', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(9,  9,  299.00, 'Debit Card',  'SUCCESS', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(10, 10, 299.00, 'UPI',         'SUCCESS', DATE_SUB(NOW(), INTERVAL 60 DAY)),
(11, 11, 299.00, 'Credit Card', 'SUCCESS', DATE_SUB(NOW(), INTERVAL 20 DAY)),
(12, 12, 149.00, 'UPI',         'SUCCESS', DATE_SUB(NOW(), INTERVAL 5 DAY)),
(13, 13, 149.00, 'Debit Card',  'FAILED',  DATE_SUB(NOW(), INTERVAL 5 DAY)),
(14, 14, 499.00, 'Credit Card', 'SUCCESS', DATE_SUB(NOW(), INTERVAL 3 DAY)),
(15, 15, 499.00, 'UPI',         'SUCCESS', DATE_SUB(NOW(), INTERVAL 3 DAY)),
(1,  16, 149.00, 'UPI',         'SUCCESS', DATE_SUB(NOW(), INTERVAL 70 DAY));

-- Genres
INSERT INTO genres (genre_name) VALUES
('Action'), ('Drama'), ('Comedy'), ('Thriller'), ('Sci-Fi'), ('Romance');

-- Content (title, description, year, type, age rating, language, minutes, rating)
INSERT INTO content (title, description, release_year, content_type, age_rating, language, duration_minutes, rating) VALUES
('Inception',                  'A thief enters dreams to steal secrets.',            2010, 'Movie',  'UA', 'English', 148, 8.8),
('3 Idiots',                   'Three friends question the way education works.',    2009, 'Movie',  'U',  'Hindi',   170, 8.4),
('Sacred Games',               'A policeman races to stop a powerful crime lord.',   2018, 'Series', 'A',  'Hindi',    50, 8.5),
('Breaking Bad',               'A chemistry teacher turns to making drugs.',         2008, 'Series', 'A',  'English',  47, 9.5),
('Dangal',                     'A father trains his daughters to be wrestlers.',     2016, 'Movie',  'U',  'Hindi',   161, 8.3),
('The Dark Knight',            'Batman faces the Joker in Gotham City.',             2008, 'Movie',  'UA', 'English', 152, 9.0),
('Panchayat',                  'An engineer takes a job as a village secretary.',    2020, 'Series', 'U',  'Hindi',    35, 8.9),
('Interstellar',               'Explorers travel through a wormhole to save Earth.', 2014, 'Movie',  'UA', 'English', 169, 8.7),
('Stranger Things',            'Kids uncover secrets in a small town.',              2016, 'Series', 'UA', 'English',  50, 8.7),
('Zindagi Na Milegi Dobara',   'Three friends go on a road trip across Spain.',      2011, 'Movie',  'UA', 'Hindi',   155, 8.2),
('Mirzapur',                   'A crime family fights for control of a region.',     2018, 'Series', 'A',  'Hindi',    50, 8.4),
('Chhichhore',                 'College friends teach a lesson about failure.',      2019, 'Movie',  'UA', 'Hindi',   143, 7.5);

-- Content <-> Genre links
INSERT INTO content_genre (content_id, genre_id) VALUES
(1,5),(1,4),(2,3),(2,2),(3,4),(3,2),(4,2),(4,4),(5,2),(6,1),(6,4),(7,3),(7,2),
(8,5),(8,2),(9,5),(9,4),(10,3),(10,2),(10,6),(11,1),(11,4),(12,3),(12,2);

-- Watch history (user_id, content_id, minutes watched)
INSERT INTO watch_history (user_id, content_id, watch_time) VALUES
(1,4,45),(2,4,47),(3,4,30),(4,4,47),(5,4,20),
(1,1,148),(2,1,100),(3,1,148),(6,1,60),
(7,6,152),(8,6,120),(9,6,152),
(10,7,35),(11,7,35),(1,7,35),
(12,2,170),(13,2,90),
(14,8,169),(15,8,80),
(2,9,50),(3,9,50),
(4,5,161),(5,10,155),(6,3,50),(7,11,45);


/* =====================================================================
   PART 3 : VIEWS  (a view is a saved SELECT query you can use like a table)
   ===================================================================== */

-- 9.1 High Rated Content View (simple view): content with rating 8.5 or more
CREATE VIEW vw_high_rated_content AS
SELECT content_id, title, content_type, release_year, language, rating
FROM content
WHERE rating >= 8.5;

-- 9.2 User Subscription Details View (complex view with JOINs)
CREATE VIEW vw_user_subscription_details AS
SELECT u.user_id,
       u.full_name,
       u.email,
       p.plan_name,
       p.price,
       p.video_quality,
       s.subscription_id,
       s.start_date,
       s.end_date,
       s.status
FROM users u
JOIN user_subscriptions s    ON u.user_id = s.user_id
JOIN subscription_plans p    ON s.plan_id = p.plan_id;

-- 9.3 Revenue Summary View (GROUP BY): money collected per payment method
CREATE VIEW vw_revenue_summary AS
SELECT payment_method,
       COUNT(*)    AS total_payments,
       SUM(amount) AS total_revenue
FROM payments
WHERE payment_status = 'SUCCESS'
GROUP BY payment_method;


/* =====================================================================
   PART 4 : FUNCTIONS  (a function takes input and RETURNS one value)
   DELIMITER $$ lets us use ";" inside the body without ending the command.
   ===================================================================== */

DELIMITER $$

-- 11.1 Get total revenue (adds up only successful payments)
CREATE FUNCTION fn_total_revenue()
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2);
    SELECT IFNULL(SUM(amount), 0) INTO v_total
    FROM payments
    WHERE payment_status = 'SUCCESS';
    RETURN v_total;
END$$

-- 11.2 Count subscriptions of a user
CREATE FUNCTION fn_count_user_subscriptions(p_user_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT;
    SELECT COUNT(*) INTO v_count
    FROM user_subscriptions
    WHERE user_id = p_user_id;
    RETURN v_count;
END$$

-- 11.3 Check subscription status: returns ACTIVE / EXPIRED / CANCELLED / NOT FOUND
CREATE FUNCTION fn_check_subscription_status(p_subscription_id INT)
RETURNS VARCHAR(20)
READS SQL DATA
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_end_date DATE;
    DECLARE v_found INT;

    SELECT COUNT(*) INTO v_found
    FROM user_subscriptions
    WHERE subscription_id = p_subscription_id;

    IF v_found = 0 THEN
        RETURN 'NOT FOUND';
    END IF;

    SELECT status, end_date INTO v_status, v_end_date
    FROM user_subscriptions
    WHERE subscription_id = p_subscription_id;

    IF v_status = 'CANCELLED' THEN
        RETURN 'CANCELLED';
    ELSEIF v_end_date < CURDATE() THEN
        RETURN 'EXPIRED';
    ELSE
        RETURN 'ACTIVE';
    END IF;
END$$

-- 11.4 Get total views of a content
CREATE FUNCTION fn_total_views_of_content(p_content_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_views INT;
    SELECT COUNT(*) INTO v_views
    FROM watch_history
    WHERE content_id = p_content_id;
    RETURN v_views;
END$$

DELIMITER ;


/* =====================================================================
   PART 5 : STORED PROCEDURES (a saved block of SQL you run with CALL)
   Each one checks the input first. SIGNAL SQLSTATE '45000' stops the
   procedure and shows our own error message (this is the error handling).
   ===================================================================== */

DELIMITER $$

-- 10.1 Register new user  (also used for SRS 3: "Add new user")
CREATE PROCEDURE sp_register_user(
    IN p_full_name VARCHAR(100),
    IN p_email     VARCHAR(150),
    IN p_password  VARCHAR(255),
    IN p_phone     VARCHAR(15)
)
BEGIN
    IF p_full_name IS NULL OR TRIM(p_full_name) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Full name is required';
    END IF;

    IF p_email IS NULL OR p_email NOT LIKE '%_@_%._%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A valid email is required';
    END IF;

    IF p_password IS NULL OR CHAR_LENGTH(p_password) < 6 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Password must be at least 6 characters';
    END IF;

    -- duplicate email check
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email is already registered';
    END IF;

    -- duplicate phone check (phone is optional)
    IF p_phone IS NOT NULL AND EXISTS (SELECT 1 FROM users WHERE phone = p_phone) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phone number is already registered';
    END IF;

    INSERT INTO users (full_name, email, password, phone)
    VALUES (TRIM(p_full_name), p_email, SHA2(p_password, 256), p_phone);

    SELECT LAST_INSERT_ID() AS new_user_id, 'User registered successfully' AS message;
END$$

-- 10.2 Add subscription (assign a plan to a user)
-- p_subscription_id is an OUT parameter: the procedure gives back the new id.
CREATE PROCEDURE sp_add_subscription(
    IN  p_user_id         INT,
    IN  p_plan_id         INT,
    OUT p_subscription_id INT
)
BEGIN
    DECLARE v_days INT;

    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User does not exist';
    END IF;

    IF EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id AND status <> 'ACTIVE') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User account is not active';
    END IF;

    SELECT duration_days INTO v_days
    FROM subscription_plans
    WHERE plan_id = p_plan_id;

    IF v_days IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subscription plan does not exist';
    END IF;

    -- a user can have only one running subscription at a time
    IF EXISTS (SELECT 1 FROM user_subscriptions
               WHERE user_id = p_user_id AND status = 'ACTIVE' AND end_date >= CURDATE()) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User already has an active subscription';
    END IF;

    INSERT INTO user_subscriptions (user_id, plan_id, start_date, end_date, status)
    VALUES (p_user_id, p_plan_id, CURDATE(), DATE_ADD(CURDATE(), INTERVAL v_days DAY), 'ACTIVE');

    SET p_subscription_id = LAST_INSERT_ID();

    SELECT p_subscription_id AS new_subscription_id, 'Subscription added successfully' AS message;
END$$

-- 10.3 Add watch history
CREATE PROCEDURE sp_add_watch_history(
    IN p_user_id    INT,
    IN p_content_id INT,
    IN p_watch_time INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User does not exist';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM content WHERE content_id = p_content_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Content does not exist';
    END IF;

    IF p_watch_time IS NULL OR p_watch_time < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Watch time must be 0 or more minutes';
    END IF;

    INSERT INTO watch_history (user_id, content_id, watch_time)
    VALUES (p_user_id, p_content_id, p_watch_time);

    SELECT LAST_INSERT_ID() AS new_history_id, 'Watch record added successfully' AS message;
END$$

-- 10.4 Record payment
CREATE PROCEDURE sp_record_payment(
    IN p_user_id         INT,
    IN p_subscription_id INT,
    IN p_amount          DECIMAL(8,2),
    IN p_payment_method  VARCHAR(50)
)
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must be greater than 0';
    END IF;

    IF p_payment_method IS NULL OR TRIM(p_payment_method) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment method is required';
    END IF;

    -- the subscription must exist AND belong to this user
    IF NOT EXISTS (SELECT 1 FROM user_subscriptions
                   WHERE subscription_id = p_subscription_id AND user_id = p_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subscription not found for this user';
    END IF;

    INSERT INTO payments (user_id, subscription_id, amount, payment_method)
    VALUES (p_user_id, p_subscription_id, p_amount, p_payment_method);

    SELECT LAST_INSERT_ID() AS new_payment_id, 'Payment recorded successfully' AS message;
END$$

-- 10.5 Cancel subscription
CREATE PROCEDURE sp_cancel_subscription(
    IN p_subscription_id INT
)
BEGIN
    DECLARE v_status VARCHAR(20);

    SELECT status INTO v_status
    FROM user_subscriptions
    WHERE subscription_id = p_subscription_id;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subscription does not exist';
    END IF;

    IF v_status = 'CANCELLED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subscription is already cancelled';
    END IF;

    UPDATE user_subscriptions
    SET status = 'CANCELLED'
    WHERE subscription_id = p_subscription_id;

    SELECT 'Subscription cancelled successfully' AS message;
END$$

-- Extra: Add new content (SRS section 4)
CREATE PROCEDURE sp_add_content(
    IN p_title            VARCHAR(200),
    IN p_description      TEXT,
    IN p_release_year     INT,
    IN p_content_type     VARCHAR(20),
    IN p_age_rating       VARCHAR(10),
    IN p_language         VARCHAR(50),
    IN p_duration_minutes INT,
    IN p_rating           DECIMAL(3,1)
)
BEGIN
    IF p_title IS NULL OR TRIM(p_title) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Title is required';
    END IF;

    IF p_content_type NOT IN ('Movie', 'Series') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Content type must be Movie or Series';
    END IF;

    IF p_rating < 0 OR p_rating > 10 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Rating must be between 0 and 10';
    END IF;

    INSERT INTO content (title, description, release_year, content_type, age_rating,
                         language, duration_minutes, rating)
    VALUES (TRIM(p_title), p_description, p_release_year, p_content_type, p_age_rating,
            p_language, p_duration_minutes, p_rating);

    SELECT LAST_INSERT_ID() AS new_content_id, 'Content added successfully' AS message;
END$$

-- Extra: Add subscription plan (SRS section 5)
CREATE PROCEDURE sp_add_plan(
    IN p_plan_name     VARCHAR(50),
    IN p_price         DECIMAL(8,2),
    IN p_duration_days INT,
    IN p_video_quality VARCHAR(20)
)
BEGIN
    IF p_plan_name IS NULL OR TRIM(p_plan_name) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Plan name is required';
    END IF;

    IF p_price IS NULL OR p_price <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Price must be greater than 0';
    END IF;

    IF p_duration_days IS NULL OR p_duration_days <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Duration must be greater than 0 days';
    END IF;

    IF EXISTS (SELECT 1 FROM subscription_plans WHERE plan_name = p_plan_name) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Plan name already exists';
    END IF;

    INSERT INTO subscription_plans (plan_name, price, duration_days, video_quality)
    VALUES (TRIM(p_plan_name), p_price, p_duration_days, p_video_quality);

    SELECT LAST_INSERT_ID() AS new_plan_id, 'Plan added successfully' AS message;
END$$

DELIMITER ;


/* =====================================================================
   PART 6 : USER MANAGEMENT MODULE  (SRS section 3)
   ===================================================================== */

-- 6.1 Add new user (stored procedure)
CALL sp_register_user('Test User', 'test.user@example.com', 'test@123', '9000000000');

-- 6.2 Update user details
UPDATE users
SET full_name = 'Aarav K Sharma',
    phone     = '9999900001'
WHERE user_id = 1;

-- 6.3 Delete user (we delete the test user we just added)
DELETE FROM users
WHERE email = 'test.user@example.com';

-- 6.4 Fetch all users (password is left out on purpose)
SELECT user_id, full_name, email, phone, created_at, status
FROM users;

-- 6.5 Check duplicate email: result 1 = email already used, 0 = free
SELECT COUNT(*) AS email_already_used
FROM users
WHERE email = 'aarav@example.com';
-- The UNIQUE key on users.email also blocks duplicates by itself.

-- 6.6 Count total users
SELECT COUNT(*) AS total_users
FROM users;


/* =====================================================================
   PART 7 : CONTENT MANAGEMENT MODULE  (SRS section 4)
   ===================================================================== */

-- 7.1 Add new content (stored procedure)
CALL sp_add_content('Scam 1992', 'The rise and fall of a stock market broker.', 2020, 'Series', 'UA', 'Hindi', 50, 9.2);
CALL sp_add_content('Temporary Test Movie', 'This will be deleted soon.', 2024, 'Movie', 'U', 'English', 90, 5.0);

-- 7.2 Update content
UPDATE content
SET rating = 7.8,
    description = 'Friends from college share a lesson about failure.'
WHERE title = 'Chhichhore';

-- 7.3 Delete content
DELETE FROM content
WHERE title = 'Temporary Test Movie';

-- 7.4 Fetch content sorted by rating (highest first)
SELECT content_id, title, content_type, release_year, rating
FROM content
ORDER BY rating DESC;

-- 7.5 High rated content (uses the view from PART 3)
SELECT * FROM vw_high_rated_content;

-- 7.6 Content released after a given year (subquery)
-- The inner query finds the release year of "Dangal" (2016),
-- the outer query lists everything released after that year.
SELECT title, content_type, release_year
FROM content
WHERE release_year > (SELECT release_year FROM content WHERE title = 'Dangal')
ORDER BY release_year;


/* =====================================================================
   PART 8 : SUBSCRIPTION PLAN MODULE  (SRS section 5)
   ===================================================================== */

-- 8.1 Add subscription plan (stored procedure)
CALL sp_add_plan('Mobile Only', 99.00, 30, 'SD');

-- 8.2 Update plan details
UPDATE subscription_plans
SET price = 129.00
WHERE plan_name = 'Mobile Only';

-- 8.3 Count number of plans
SELECT COUNT(*) AS total_plans
FROM subscription_plans;

-- 8.4 Plan name must be unique (UNIQUE key on plan_name)
SELECT plan_id, plan_name, price, duration_days, video_quality
FROM subscription_plans;


/* =====================================================================
   PART 9 : SUBSCRIPTION MANAGEMENT MODULE  (SRS section 6)
   ===================================================================== */

-- 9.1 Assign subscription to a user.
-- User 10's old subscription expired, so they can take the Premium plan (3).
-- @new_sub_id receives the id of the new subscription (OUT parameter).
CALL sp_add_subscription(10, 3, @new_sub_id);
SELECT @new_sub_id AS new_subscription_id;

-- ...and the user pays for it:
CALL sp_record_payment(10, @new_sub_id, 499.00, 'UPI');


-- 9.2 Subscription details of a user (JOIN users + subscriptions + plans)
SELECT u.full_name, u.email, p.plan_name, s.start_date, s.end_date, s.status
FROM users u
JOIN user_subscriptions s ON u.user_id = s.user_id
JOIN subscription_plans p ON s.plan_id = p.plan_id
WHERE u.user_id = 1;

-- 9.3 Active subscribers (JOIN + WHERE)
SELECT u.user_id, u.full_name, u.email, s.end_date
FROM users u
JOIN user_subscriptions s ON u.user_id = s.user_id
WHERE s.status = 'ACTIVE'
  AND s.end_date >= CURDATE();

-- 9.4 Count users per plan (GROUP BY)
SELECT p.plan_name, COUNT(DISTINCT s.user_id) AS total_users
FROM subscription_plans p
LEFT JOIN user_subscriptions s ON p.plan_id = s.plan_id
GROUP BY p.plan_id, p.plan_name;

-- 9.5 Plans with more than 10 users (GROUP BY + HAVING)
-- WHERE filters rows BEFORE grouping, HAVING filters groups AFTER grouping.
SELECT p.plan_name, COUNT(DISTINCT s.user_id) AS total_users
FROM subscription_plans p
JOIN user_subscriptions s ON p.plan_id = s.plan_id
GROUP BY p.plan_id, p.plan_name
HAVING COUNT(DISTINCT s.user_id) > 10;

-- 9.6 Check if a subscription is active (function)
SELECT subscription_id,
       user_id,
       fn_check_subscription_status(subscription_id) AS current_status
FROM user_subscriptions;

-- Use the other function: how many subscriptions has user 1 had?
SELECT fn_count_user_subscriptions(1) AS subscriptions_of_user_1;

-- Cancel a subscription (stored procedure) and check it again
CALL sp_cancel_subscription(9);
SELECT fn_check_subscription_status(9) AS status_of_subscription_9;   -- CANCELLED

-- The complex view from PART 3
SELECT * FROM vw_user_subscription_details;


/* =====================================================================
   PART 10 : WATCH HISTORY MODULE  (SRS section 7)
   ===================================================================== */

-- 10.1 Insert watch record (stored procedure)
CALL sp_add_watch_history(1, 8, 120);

-- 10.2 Watch history of a user (JOIN users + watch_history + content)
SELECT u.full_name, c.title, w.watch_time AS minutes_watched, w.watched_at
FROM users u
JOIN watch_history w ON u.user_id = w.user_id
JOIN content c       ON w.content_id = c.content_id
WHERE u.user_id = 1
ORDER BY w.watched_at DESC;

-- 10.3 Total views per content (GROUP BY)
SELECT c.title, COUNT(w.history_id) AS total_views
FROM content c
LEFT JOIN watch_history w ON c.content_id = w.content_id
GROUP BY c.content_id, c.title
ORDER BY total_views DESC;

-- Same idea with the function (views of content 4):
SELECT fn_total_views_of_content(4) AS views_of_breaking_bad;

-- 10.4 Most watched content (GROUP BY + ORDER BY + LIMIT 1)
SELECT c.title, COUNT(w.history_id) AS total_views
FROM watch_history w
JOIN content c ON w.content_id = c.content_id
GROUP BY c.content_id, c.title
ORDER BY total_views DESC
LIMIT 1;

-- 10.5 Which user watched which content (JOIN watch_history + content)
SELECT u.full_name, c.title, c.content_type, w.watch_time
FROM watch_history w
JOIN content c ON w.content_id = c.content_id
JOIN users u   ON w.user_id = u.user_id
ORDER BY u.full_name;


/* =====================================================================
   PART 11 : PAYMENT MANAGEMENT MODULE  (SRS section 8)
   ===================================================================== */

-- 11.1 Record payment (stored procedure) - user 12 renews the Basic plan
CALL sp_record_payment(12, 12, 149.00, 'Credit Card');

-- 11.2 Payment history (JOIN subscriptions + payments + plans)
SELECT pay.payment_id, s.subscription_id, pl.plan_name,
       pay.amount, pay.payment_method, pay.payment_status, pay.payment_date
FROM user_subscriptions s
JOIN payments pay          ON s.subscription_id = pay.subscription_id
JOIN subscription_plans pl ON s.plan_id = pl.plan_id
ORDER BY pay.payment_date DESC;

-- 11.3 Total revenue (function, successful payments only)
SELECT fn_total_revenue() AS total_revenue;

-- 11.4 Revenue per plan (JOIN + GROUP BY)
SELECT pl.plan_name, SUM(pay.amount) AS plan_revenue
FROM payments pay
JOIN user_subscriptions s  ON pay.subscription_id = s.subscription_id
JOIN subscription_plans pl ON s.plan_id = pl.plan_id
WHERE pay.payment_status = 'SUCCESS'
GROUP BY pl.plan_id, pl.plan_name
ORDER BY plan_revenue DESC;

-- 11.5 Users paying above the average payment (subquery)
SELECT DISTINCT u.full_name, pay.amount
FROM payments pay
JOIN users u ON pay.user_id = u.user_id
WHERE pay.amount > (SELECT AVG(amount) FROM payments)
ORDER BY pay.amount DESC;

-- Revenue summary view from PART 3
SELECT * FROM vw_revenue_summary;


/* =====================================================================
   PART 12 : DATA INTEGRITY  (SRS section 12)
   ===================================================================== */

-- Maintain Primary Keys in all tables  -> every table has a PRIMARY KEY (PART 1)
-- Maintain Foreign Key relationships   -> FOREIGN KEY ... REFERENCES (PART 1)
-- Prevent duplicate emails/plan names  -> UNIQUE on users.email and plan_name (PART 1)
-- Prevent orphan records               -> ON DELETE CASCADE removes child rows;
--                                         a plan that is in use cannot be deleted
-- Validation and error handling        -> every stored procedure checks its input and
--                                         uses SIGNAL to show a clear error message

-- Check: each query must return 0 rows (no orphan records)
SELECT * FROM user_subscriptions WHERE user_id NOT IN (SELECT user_id FROM users);
SELECT * FROM user_subscriptions WHERE plan_id NOT IN (SELECT plan_id FROM subscription_plans);
SELECT * FROM watch_history      WHERE content_id NOT IN (SELECT content_id FROM content);
SELECT * FROM payments           WHERE subscription_id NOT IN (SELECT subscription_id FROM user_subscriptions);

-- ======================== END OF SCRIPT ========================
