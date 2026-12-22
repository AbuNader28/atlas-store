-- Atlas store database (import in phpMyAdmin)
DROP DATABASE IF EXISTS atlas; -- start fresh on re-import
CREATE DATABASE atlas CHARACTER SET utf8mb4;
USE atlas;

CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('buyer','admin') NOT NULL DEFAULT 'buyer'
);

-- id is text so links like product.html?id=laptop still work
CREATE TABLE products (
    id VARCHAR(30) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price INT NOT NULL,
    image VARCHAR(100) NOT NULL,
    description VARCHAR(255) NOT NULL,
    is_used TINYINT NOT NULL DEFAULT 0,
    status ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
    seller_id INT NULL, -- who added it
    FOREIGN KEY (seller_id) REFERENCES users(id)
);

CREATE TABLE orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NULL,
    product_id VARCHAR(30) NOT NULL,
    quantity INT NOT NULL,
    total INT NOT NULL,
    fullname VARCHAR(100) NOT NULL,
    phone VARCHAR(11) NOT NULL,
    address VARCHAR(255) NOT NULL,
    payment VARCHAR(10) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (product_id) REFERENCES products(id)
);

CREATE TABLE reviews (
    id INT AUTO_INCREMENT PRIMARY KEY,
    product_id VARCHAR(30) NOT NULL,
    author VARCHAR(100) NOT NULL,
    comment VARCHAR(255) NOT NULL,
    FOREIGN KEY (product_id) REFERENCES products(id)
);

CREATE TABLE messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL,
    subject VARCHAR(100) NOT NULL,
    message TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO products (id, name, price, image, description, is_used) VALUES
('laptop', 'Laptop', 15000, 'images/laptop.jpg', 'Fast laptop for study and work.', 0),
('phone', 'Smartphone', 8500, 'images/phone.jpg', '6.5-inch screen and dual camera.', 0),
('headphones', 'Headphones', 600, 'images/headphones.jpg', 'Wireless Bluetooth headphones.', 0),
('tshirt', 'T-shirt', 350, 'images/tshirt.jpg', '100% Egyptian cotton T-shirt.', 0),
('jeans', 'Jeans', 700, 'images/jeans.jpg', 'Classic straight-fit denim jeans.', 0),
('book', 'Story Book', 120, 'images/book.jpg', 'Bestselling paperback novel.', 0),
('lamp', 'Desk Lamp', 250, 'images/lamp.jpg', 'Adjustable LED study lamp.', 0),
('watch', 'Watch', 900, 'images/watch.jpg', 'Water-resistant leather watch.', 0),
('used-phone', 'Used Phone', 3500, 'images/used-phone.jpg', 'Tested used phone with charger.', 1),
('used-book', 'Used Textbook', 60, 'images/used-book.jpg', 'Clean used university textbook.', 1);

UPDATE products SET status = 'approved';

-- test login: user@atlas.com / 123456
INSERT INTO users (name, email, password) VALUES
('Test User', 'user@atlas.com', '$2y$12$4O8i2fKSn0aPFGpheveXVe9AEaM/d.yEHtP3L3GPY12hSsbE2Ucyq');

-- admin login: admin@atlas.com / 123456
INSERT INTO users (name, email, password, role) VALUES
('Admin', 'admin@atlas.com', '$2y$12$4O8i2fKSn0aPFGpheveXVe9AEaM/d.yEHtP3L3GPY12hSsbE2Ucyq', 'admin');

INSERT INTO reviews (product_id, author, comment) VALUES
('laptop', 'Mona, Cairo', 'Great quality and fast delivery to Cairo!'),
('laptop', 'Omar, Alexandria', 'Good price and cash on delivery made it very easy.');
