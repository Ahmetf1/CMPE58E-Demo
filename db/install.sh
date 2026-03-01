#!/bin/bash
set -e

echo "=== Starting Database Tier Installation ==="

# Update package lists
echo "Updating package lists..."
apt-get update

# Install MySQL Server
echo "Installing MySQL Server..."
DEBIAN_FRONTEND=noninteractive apt-get install -y mysql-server

# Start MySQL service
echo "Starting MySQL service..."
systemctl start mysql
systemctl enable mysql

# Wait for MySQL to be ready
echo "Waiting for MySQL to be ready..."
sleep 10

# Configure MySQL to listen on all interfaces
echo "Configuring MySQL to accept remote connections..."
cat > /etc/mysql/mysql.conf.d/remote-access.cnf << EOF
[mysqld]
bind-address = 0.0.0.0
EOF

# Restart MySQL to apply configuration
systemctl restart mysql
sleep 5

# Set database credentials
DB_USER="${DB_USER:-appuser}"
DB_PASSWORD="${DB_PASSWORD:-securepass123}"
DB_NAME="${DB_NAME:-inventory}"

echo "Creating database and user..."

# Create database, user, and grant privileges
mysql << EOF
-- Create database
CREATE DATABASE IF NOT EXISTS $DB_NAME;

-- Create user (% allows from any host)
CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$DB_PASSWORD';

-- Grant privileges
GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'%';
FLUSH PRIVILEGES;

-- Show created user
SELECT User, Host FROM mysql.user WHERE User = '$DB_USER';
EOF

# Initialize database schema
echo "Initializing database schema..."
APP_DIR="/opt/webapp"

if [ -f "$APP_DIR/db/init.sql" ]; then
    mysql $DB_NAME < $APP_DIR/db/init.sql
    echo "✓ Database schema initialized"
else
    echo "⚠ init.sql not found, creating basic schema..."
    mysql $DB_NAME << 'EOF'
CREATE TABLE IF NOT EXISTS items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO items (name, description) VALUES
('Sample Item 1', 'This is a sample inventory item'),
('Sample Item 2', 'Another sample item for testing');
EOF
fi

# Verify installation
echo "Verifying database setup..."

ITEM_COUNT=$(mysql -N -e "SELECT COUNT(*) FROM $DB_NAME.items;")
echo "Total items in database: $ITEM_COUNT"

if [ "$ITEM_COUNT" -gt 0 ]; then
    echo "✓ Database initialized successfully with sample data"
else
    echo "⚠ Database initialized but no sample data found"
fi

# Test remote connection
echo "Testing database connectivity..."
mysql -u $DB_USER -p$DB_PASSWORD -e "SELECT 1;" && echo "✓ Database authentication successful"

# Display connection info
echo ""
echo "=== Database Configuration ==="
echo "Database: $DB_NAME"
echo "User: $DB_USER"
echo "Password: $DB_PASSWORD"
echo "Host: $(hostname -I | awk '{print $1}')"
echo "Port: 3306"
echo ""

# Show MySQL status
systemctl status mysql --no-pager | head -n 10

echo "=== Database Tier Installation Complete ==="
