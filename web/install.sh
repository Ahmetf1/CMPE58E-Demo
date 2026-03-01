#!/bin/bash
set -e

echo "=== Starting Web Tier Installation ==="

# Update package lists
echo "Updating package lists..."
apt-get update

# Install dependencies
echo "Installing system dependencies..."
apt-get install -y python3 python3-pip python3-venv nginx git

# Create application directory
echo "Setting up application directory..."
APP_DIR="/opt/webapp"
mkdir -p $APP_DIR

# If not already cloned, clone the repo (for manual testing)
if [ ! -d "$APP_DIR/web" ]; then
    echo "Application code not found, ensure it's cloned by Terraform"
    exit 1
fi

# Create Python virtual environment
echo "Creating Python virtual environment..."
cd $APP_DIR/web
python3 -m venv venv
source venv/bin/activate

# Install Python dependencies
echo "Installing Python dependencies..."
pip install --upgrade pip
pip install -r requirements.txt

# Set environment variables (will be overridden by systemd service)
export DB_HOST="${DB_HOST:-localhost}"
export DB_USER="${DB_USER:-appuser}"
export DB_PASSWORD="${DB_PASSWORD:-securepass123}"
export DB_NAME="${DB_NAME:-inventory}"

echo "Database configured: $DB_HOST"

# Create systemd service file
echo "Creating systemd service..."
cat > /etc/systemd/system/flask-app.service << EOF
[Unit]
Description=Flask Inventory Application
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=$APP_DIR/web
Environment="DB_HOST=$DB_HOST"
Environment="DB_USER=$DB_USER"
Environment="DB_PASSWORD=$DB_PASSWORD"
Environment="DB_NAME=$DB_NAME"
ExecStart=$APP_DIR/web/venv/bin/gunicorn --bind 127.0.0.1:5000 --workers 2 app:app
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Configure Nginx
echo "Configuring Nginx..."
cat > /etc/nginx/sites-available/flask-app << 'EOF'
server {
    listen 80;
    server_name _;

    access_log /var/log/nginx/flask-app-access.log;
    error_log /var/log/nginx/flask-app-error.log;

    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /static {
        alias /opt/webapp/web/static;
        expires 30d;
    }
}
EOF

# Enable Nginx site
ln -sf /etc/nginx/sites-available/flask-app /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default

# Test Nginx configuration
nginx -t

# Start and enable services
echo "Starting services..."
systemctl daemon-reload
systemctl enable flask-app
systemctl start flask-app
systemctl restart nginx

echo "Waiting for application to start..."
sleep 5

# Verify services are running
if systemctl is-active --quiet flask-app; then
    echo "✓ Flask application is running"
else
    echo "✗ Flask application failed to start"
    journalctl -u flask-app -n 50
    exit 1
fi

if systemctl is-active --quiet nginx; then
    echo "✓ Nginx is running"
else
    echo "✗ Nginx failed to start"
    exit 1
fi

# Test local connectivity
echo "Testing local connectivity..."
sleep 2
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost/api/health)
if [ "$HTTP_CODE" == "200" ]; then
    echo "✓ Application health check passed"
else
    echo "✗ Application health check failed (HTTP $HTTP_CODE)"
fi

echo "=== Web Tier Installation Complete ==="
echo "Application accessible at: http://$(hostname -I | awk '{print $1}')"
