#!/usr/bin/env python3
"""
Simple Flask application for inventory management.
Demonstrates two-tier architecture for cloud security course.
MySQL version - requires separate database server.
"""

import os
import sys
from flask import Flask, request, jsonify, send_from_directory
import pymysql
from datetime import datetime
import logging

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

app = Flask(__name__, static_folder='static')

# Database configuration from environment variables
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'user': os.getenv('DB_USER', 'appuser'),
    'password': os.getenv('DB_PASSWORD', 'securepass123'),
    'database': os.getenv('DB_NAME', 'inventory'),
    'charset': 'utf8mb4',
    'cursorclass': pymysql.cursors.DictCursor
}

logger.info(f"Database configuration: Host={DB_CONFIG['host']}, DB={DB_CONFIG['database']}")


def get_db_connection():
    """Create and return a database connection."""
    try:
        connection = pymysql.connect(**DB_CONFIG)
        logger.info("Database connection successful")
        return connection
    except Exception as e:
        logger.error(f"Database connection failed: {str(e)}")
        raise


@app.route('/')
def index():
    """Serve the main web UI."""
    return send_from_directory('static', 'index.html')


@app.route('/api/health', methods=['GET'])
def health():
    """Health check endpoint for web tier."""
    return jsonify({
        'status': 'healthy',
        'service': 'web-tier',
        'timestamp': datetime.now().isoformat()
    }), 200


@app.route('/api/db-health', methods=['GET'])
def db_health():
    """Health check endpoint that verifies database connectivity."""
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        cursor.execute("SELECT 1")
        cursor.close()
        conn.close()
        
        return jsonify({
            'status': 'healthy',
            'database': 'connected',
            'db_host': DB_CONFIG['host'],
            'timestamp': datetime.now().isoformat()
        }), 200
    except Exception as e:
        logger.error(f"Database health check failed: {str(e)}")
        return jsonify({
            'status': 'unhealthy',
            'database': 'disconnected',
            'error': str(e),
            'timestamp': datetime.now().isoformat()
        }), 503


@app.route('/api/items', methods=['GET'])
def get_items():
    """Get all inventory items."""
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        
        cursor.execute("""
            SELECT id, name, description, created_at 
            FROM items 
            ORDER BY created_at DESC
        """)
        
        items = cursor.fetchall()
        cursor.close()
        conn.close()
        
        logger.info(f"Retrieved {len(items)} items")
        
        return jsonify({
            'success': True,
            'count': len(items),
            'items': items
        }), 200
        
    except Exception as e:
        logger.error(f"Error retrieving items: {str(e)}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/items', methods=['POST'])
def add_item():
    """Add a new inventory item."""
    try:
        data = request.get_json()
        
        if not data or 'name' not in data:
            return jsonify({
                'success': False,
                'error': 'Name is required'
            }), 400
        
        name = data['name']
        description = data.get('description', '')
        
        conn = get_db_connection()
        cursor = conn.cursor()
        
        cursor.execute("""
            INSERT INTO items (name, description, created_at)
            VALUES (%s, %s, NOW())
        """, (name, description))
        
        conn.commit()
        item_id = cursor.lastrowid
        
        cursor.close()
        conn.close()
        
        logger.info(f"Added new item: {name} (ID: {item_id})")
        
        return jsonify({
            'success': True,
            'message': 'Item added successfully',
            'item_id': item_id
        }), 201
        
    except Exception as e:
        logger.error(f"Error adding item: {str(e)}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/items/<int:item_id>', methods=['DELETE'])
def delete_item(item_id):
    """Delete an inventory item."""
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        
        cursor.execute("DELETE FROM items WHERE id = %s", (item_id,))
        conn.commit()
        
        if cursor.rowcount == 0:
            cursor.close()
            conn.close()
            return jsonify({
                'success': False,
                'error': 'Item not found'
            }), 404
        
        cursor.close()
        conn.close()
        
        logger.info(f"Deleted item ID: {item_id}")
        
        return jsonify({
            'success': True,
            'message': 'Item deleted successfully'
        }), 200
        
    except Exception as e:
        logger.error(f"Error deleting item: {str(e)}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


if __name__ == '__main__':
    # Development server - in production, use gunicorn/uwsgi
    app.run(host='0.0.0.0', port=5000, debug=False)
