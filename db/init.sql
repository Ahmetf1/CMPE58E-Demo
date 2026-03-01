-- Database initialization script for inventory application

-- Create database if not exists
CREATE DATABASE IF NOT EXISTS inventory;

USE inventory;

-- Create items table
CREATE TABLE IF NOT EXISTS items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Insert sample data
INSERT INTO items (name, description) VALUES
('Laptop - Dell XPS 15', 'High-performance laptop for development work'),
('Monitor - LG UltraWide', '34-inch curved monitor with 3440x1440 resolution'),
('Keyboard - Mechanical', 'RGB mechanical keyboard with cherry MX switches'),
('Mouse - Logitech MX Master', 'Wireless ergonomic mouse'),
('Webcam - Logitech C920', 'HD webcam for video conferences');

-- Verify data
SELECT COUNT(*) as total_items FROM items;
SELECT * FROM items ORDER BY created_at DESC LIMIT 5;
