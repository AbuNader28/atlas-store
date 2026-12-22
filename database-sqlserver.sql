-- Atlas store database for SQL Server (run once)
CREATE DATABASE atlas;
GO
USE atlas;
GO

CREATE TABLE users (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(10) NOT NULL DEFAULT 'buyer'
);

-- id is text so links like product.html?id=laptop still work
CREATE TABLE products (
    id VARCHAR(30) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price INT NOT NULL,
    image VARCHAR(100) NOT NULL,
    description VARCHAR(255) NOT NULL,
    is_used BIT NOT NULL DEFAULT 0,
    status VARCHAR(10) NOT NULL DEFAULT 'pending',
    seller_id INT NULL, -- who added it
    FOREIGN KEY (seller_id) REFERENCES users(id)
);

CREATE TABLE orders (
    id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NULL,
    product_id VARCHAR(30) NOT NULL,
    quantity INT NOT NULL,
    total INT NOT NULL,
    fullname VARCHAR(100) NOT NULL,
    phone VARCHAR(11) NOT NULL,
    address VARCHAR(255) NOT NULL,
    payment VARCHAR(10) NOT NULL,
    created_at DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (product_id) REFERENCES products(id)
);

CREATE TABLE reviews (
    id INT IDENTITY(1,1) PRIMARY KEY,
    product_id VARCHAR(30) NOT NULL,
    author VARCHAR(100) NOT NULL,
    comment VARCHAR(255) NOT NULL,
    FOREIGN KEY (product_id) REFERENCES products(id)
);

CREATE TABLE messages (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL,
    subject VARCHAR(100) NOT NULL,
    message VARCHAR(1000) NOT NULL,
    created_at DATETIME DEFAULT GETDATE()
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
('Test User', 'user@atlas.com', '5bVxlmGNkKGyJ0/LWwztfQ==:is70XFnGdfkCpaMZjjZDcFlOyEI=');

-- admin login: admin@atlas.com / 123456
INSERT INTO users (name, email, password, role) VALUES
('Admin', 'admin@atlas.com', '5bVxlmGNkKGyJ0/LWwztfQ==:is70XFnGdfkCpaMZjjZDcFlOyEI=', 'admin');

INSERT INTO reviews (product_id, author, comment) VALUES
('laptop', 'Mona, Cairo', 'Great quality and fast delivery to Cairo!'),
('laptop', 'Omar, Alexandria', 'Good price and cash on delivery made it very easy.');
