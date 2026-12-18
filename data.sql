CREATE DATABASE IF NOT EXISTS atlas_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE atlas_db;

CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('buyer', 'seller', 'admin') DEFAULT 'buyer',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE products (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    icon VARCHAR(20) NOT NULL,
    category VARCHAR(50) NOT NULL,
    kind ENUM('new', 'used') DEFAULT 'new',
    description TEXT,
    specs TEXT
);

CREATE TABLE cart (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NULL,
    product_id INT NOT NULL,
    quantity INT DEFAULT 1,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
);

CREATE TABLE orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NULL,
    payment_method VARCHAR(50) NOT NULL,
    total DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    subject VARCHAR(150) NOT NULL,
    message TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO users (name, email, password, role) VALUES
('Admin', 'admin@atlas.com', '$2y$10$wH8y0bH0sY8N3sJ4kP7Z6eI8h3zJ2qQ1mN5vR8tU9xW0yZ1aB2cD3', 'admin');

INSERT INTO products (name, price, icon, category, kind, description, specs) VALUES
('Laptop', 15000.00, '💻', 'Electronics', 'new', 'A fast and light laptop for study and work. Good battery and a 1-year warranty.', 'Processor: Intel Core i5|Memory: 8 GB RAM|Storage: 256 GB SSD|Warranty: 1 year'),
('Smartphone', 8500.00, '📱', 'Electronics', 'new', 'Modern smartphone with crisp display and fast charging.', 'RAM: 6 GB|Storage: 128 GB|Battery: 5000 mAh|Warranty: 1 year'),
('Headphones', 600.00, '🎧', 'Electronics', 'new', 'Wireless over-ear headphones with clear bass.', 'Connectivity: Bluetooth 5.3|Battery: 20 hours|Warranty: 6 months'),
('T-shirt', 350.00, '👕', 'Clothing', 'new', 'Comfortable 100% cotton everyday t-shirt.', 'Material: Cotton|Sizes: S, M, L, XL|Color: Dark Navy'),
('Jeans', 700.00, '👖', 'Clothing', 'new', 'Durable straight-fit denim jeans.', 'Material: Denim|Sizes: 30, 32, 34, 36|Color: Charcoal'),
('Story Book', 120.00, '📚', 'Books', 'new', 'Engaging bestseller novel in English.', 'Pages: 320|Cover: Paperback'),
('Desk Lamp', 250.00, '💡', 'Home & Accessories', 'new', 'Adjustable LED desk lamp for studying.', 'Power: USB LED|Modes: 3 brightness levels'),
('Watch', 900.00, '⌚', 'Home & Accessories', 'new', 'Minimalist water-resistant wristwatch.', 'Water Resistance: 3 ATM|Strap: Leather'),
('Used Phone', 3500.00, '📱', 'Electronics', 'used', 'Clean second-hand smartphone in great working condition.', 'Condition: Very Good|Battery Health: 86%|Accessories: Charger'),
('Used Textbook', 60.00, '📘', 'Books', 'used', 'University textbook with minimal highlights.', 'Condition: Good|Edition: 2024');