// API Base URL
const API_BASE = '';

// DOM Elements
const addItemForm = document.getElementById('add-item-form');
const itemNameInput = document.getElementById('item-name');
const itemDescriptionInput = document.getElementById('item-description');
const addMessage = document.getElementById('add-message');
const itemsContainer = document.getElementById('items-container');
const refreshBtn = document.getElementById('refresh-btn');
const webStatus = document.getElementById('web-status');
const dbStatus = document.getElementById('db-status');

// Initialize
document.addEventListener('DOMContentLoaded', () => {
    checkHealth();
    loadItems();
    
    // Event listeners
    addItemForm.addEventListener('submit', handleAddItem);
    refreshBtn.addEventListener('click', loadItems);
    
    // Check health every 30 seconds
    setInterval(checkHealth, 30000);
});

// Check system health
async function checkHealth() {
    try {
        // Check web tier
        const webResponse = await fetch(`${API_BASE}/api/health`);
        if (webResponse.ok) {
            webStatus.textContent = '✓ Healthy';
            webStatus.className = 'status healthy';
        } else {
            webStatus.textContent = '✗ Unhealthy';
            webStatus.className = 'status unhealthy';
        }
        
        // Check database connectivity
        const dbResponse = await fetch(`${API_BASE}/api/db-health`);
        if (dbResponse.ok) {
            dbStatus.textContent = '✓ Connected';
            dbStatus.className = 'status healthy';
        } else {
            dbStatus.textContent = '✗ Disconnected';
            dbStatus.className = 'status unhealthy';
        }
    } catch (error) {
        console.error('Health check failed:', error);
        webStatus.textContent = '✗ Error';
        webStatus.className = 'status unhealthy';
        dbStatus.textContent = '✗ Error';
        dbStatus.className = 'status unhealthy';
    }
}

// Load all items
async function loadItems() {
    itemsContainer.innerHTML = '<p class="loading">Loading items...</p>';
    
    try {
        const response = await fetch(`${API_BASE}/api/items`);
        
        if (!response.ok) {
            throw new Error('Failed to load items');
        }
        
        const data = await response.json();
        
        if (data.items.length === 0) {
            itemsContainer.innerHTML = `
                <div class="empty-state">
                    <div class="empty-state-icon">📦</div>
                    <h3>No items yet</h3>
                    <p>Add your first item using the form above!</p>
                </div>
            `;
            return;
        }
        
        const itemsGrid = document.createElement('div');
        itemsGrid.className = 'items-grid';
        
        data.items.forEach(item => {
            const itemCard = createItemCard(item);
            itemsGrid.appendChild(itemCard);
        });
        
        itemsContainer.innerHTML = '';
        itemsContainer.appendChild(itemsGrid);
        
    } catch (error) {
        console.error('Error loading items:', error);
        itemsContainer.innerHTML = `
            <div class="empty-state">
                <div class="empty-state-icon">⚠️</div>
                <h3>Error loading items</h3>
                <p>${error.message}</p>
                <button class="btn btn-secondary" onclick="loadItems()">Retry</button>
            </div>
        `;
    }
}

// Create item card element
function createItemCard(item) {
    const card = document.createElement('div');
    card.className = 'item-card';
    
    const createdDate = new Date(item.created_at).toLocaleString();
    
    card.innerHTML = `
        <div class="item-name">${escapeHtml(item.name)}</div>
        <div class="item-description">${escapeHtml(item.description || 'No description')}</div>
        <div class="item-meta">
            <div>ID: ${item.id}</div>
            <div>Created: ${createdDate}</div>
        </div>
        <button class="btn btn-danger" onclick="deleteItem(${item.id})">Delete</button>
    `;
    
    return card;
}

// Handle add item form submission
async function handleAddItem(e) {
    e.preventDefault();
    
    const name = itemNameInput.value.trim();
    const description = itemDescriptionInput.value.trim();
    
    if (!name) {
        showMessage('Please enter an item name', 'error');
        return;
    }
    
    try {
        const response = await fetch(`${API_BASE}/api/items`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ name, description })
        });
        
        const data = await response.json();
        
        if (response.ok && data.success) {
            showMessage('Item added successfully!', 'success');
            itemNameInput.value = '';
            itemDescriptionInput.value = '';
            loadItems();
        } else {
            showMessage(data.error || 'Failed to add item', 'error');
        }
    } catch (error) {
        console.error('Error adding item:', error);
        showMessage('Error adding item: ' + error.message, 'error');
    }
}

// Delete item
async function deleteItem(itemId) {
    if (!confirm('Are you sure you want to delete this item?')) {
        return;
    }
    
    try {
        const response = await fetch(`${API_BASE}/api/items/${itemId}`, {
            method: 'DELETE'
        });
        
        const data = await response.json();
        
        if (response.ok && data.success) {
            loadItems();
        } else {
            alert(data.error || 'Failed to delete item');
        }
    } catch (error) {
        console.error('Error deleting item:', error);
        alert('Error deleting item: ' + error.message);
    }
}

// Show message
function showMessage(text, type) {
    addMessage.textContent = text;
    addMessage.className = `message ${type}`;
    
    setTimeout(() => {
        addMessage.className = 'message';
    }, 5000);
}

// Escape HTML to prevent XSS
function escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}
