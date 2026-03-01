#!/bin/bash

# Health check script for monitoring

check_web() {
    local ip=$1
    local status=$(curl -s -o /dev/null -w "%{http_code}" http://$ip/api/health)
    if [ "$status" == "200" ]; then
        echo "✓ Web tier healthy"
        return 0
    else
        echo "✗ Web tier unhealthy (HTTP $status)"
        return 1
    fi
}

check_db() {
    local ip=$1
    local status=$(curl -s -o /dev/null -w "%{http_code}" http://$ip/api/db-health)
    if [ "$status" == "200" ]; then
        echo "✓ Database tier healthy"
        return 0
    else
        echo "✗ Database tier unhealthy (HTTP $status)"
        return 1
    fi
}

# Main
WEB_IP=$(terraform output -raw web_vm_public_ip 2>/dev/null)

if [ -z "$WEB_IP" ]; then
    echo "Error: Could not determine web IP"
    exit 1
fi

echo "Health Check - $(date)"
check_web $WEB_IP
check_db $WEB_IP

exit 0
