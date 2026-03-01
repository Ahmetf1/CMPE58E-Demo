# Two-Tier Inventory Application (MySQL Version)

A distributed web application demonstrating two-tier architecture with separate web and database servers.

## Architecture

**Two-Tier Distributed System:**
- **Web/App Tier**: Python Flask application serving REST API and static frontend
- **Database Tier**: MySQL 8.0 server storing inventory items
- **Perfect for**: Learning cloud security, network segmentation, and distributed systems

---

## Quick Start - GCP Deployment

**Phase 1** (Default VPC - Permissive):
```bash
cd terraform-phase1
terraform init && terraform apply
```

**Phase 2** (Custom VPC - Secure):
```bash
cd terraform-phase2
terraform init && terraform apply
# Then uncomment firewall rules one-by-one
```

See documentation files for details.

---

## Components

### Web Tier (`/web/`)
- Flask application + Nginx
- Connects to MySQL database
- Static frontend (HTML/CSS/JS)

### Database Tier (`/db/`)
- MySQL 8.0 server
- Remote connections enabled
- Sample data included

---

## Environment Variables

**Web Tier:**
- `DB_HOST` - Database IP (required)
- `DB_USER` - Username (default: appuser)
- `DB_PASSWORD` - Password (default: securepass123)
- `DB_NAME` - Database name (default: inventory)

**Database Tier:**
- Same as above (used during setup)

---

## API Endpoints

- `GET /` - Web UI
- `GET /api/health` - Health check
- `GET /api/db-health` - Database connectivity
- `GET /api/items` - List items
- `POST /api/items` - Add item
- `DELETE /api/items/<id>` - Delete item

---

## Security Learning Path

### Phase 1: Identify Problems
- ⚠️ Database has public IP
- ⚠️ SSH from 0.0.0.0/0
- ⚠️ No network segmentation
- ⚠️ Hardcoded credentials

### Phase 2: Fix Problems
- ✅ Custom VPC with subnets
- ✅ Database in private subnet
- ✅ Explicit firewall rules
- ✅ Principle of least privilege

---

## Documentation

- `TEACHING_APPROACH.md` - Complete pedagogical guide
- `GCP_DEPLOYMENT_GUIDE.md` - Deployment instructions
- `terraform-phase1/` - Phase 1 configuration
- `terraform-phase2/` - Phase 2 configuration

---

## License

Educational use only.
