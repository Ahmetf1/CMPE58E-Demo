#!/bin/bash

echo "=== Testing Application Connectivity ==="
echo ""

# Get VM IPs from Terraform outputs
WEB_IP=$(terraform output -raw web_vm_public_ip 2>/dev/null)
DB_IP=$(terraform output -raw db_vm_internal_ip 2>/dev/null)

if [ -z "$WEB_IP" ]; then
    echo "Error: Could not get web VM IP. Run from Terraform directory."
    exit 1
fi

# Test 1: Web application HTTP
echo "Test 1: Web Application (HTTP)"
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://$WEB_IP/)
if [ "$HTTP_CODE" == "200" ]; then
    echo "✓ PASS - Web application accessible (HTTP $HTTP_CODE)"
else
    echo "✗ FAIL - Web application returned HTTP $HTTP_CODE"
fi
echo ""

# Test 2: API Health Check
echo "Test 2: API Health Endpoint"
curl -s http://$WEB_IP/api/health | python3 -m json.tool
echo ""

# Test 3: Database Health Check
echo "Test 3: Database Connectivity Check"
curl -s http://$WEB_IP/api/db-health | python3 -m json.tool
echo ""

# Test 4: Get Items
echo "Test 4: Retrieve Items from Database"
curl -s http://$WEB_IP/api/items | python3 -m json.tool
echo ""

# Test 5: Add Item
echo "Test 5: Add New Item"
curl -s -X POST http://$WEB_IP/api/items \
    -H "Content-Type: application/json" \
    -d '{"name":"Test Item via API","description":"Added by connectivity test"}' | python3 -m json.tool
echo ""

# Test 6: Verify Added Item
echo "Test 6: Verify Item Was Added"
curl -s http://$WEB_IP/api/items | python3 -m json.tool | grep "Test Item via API" && echo "✓ Item found" || echo "✗ Item not found"
echo ""

echo "=== Tests Complete ==="
echo ""
echo "Web UI: http://$WEB_IP"
echo "API Docs: http://$WEB_IP/api/health"
