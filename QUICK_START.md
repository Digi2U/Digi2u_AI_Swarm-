# 🚀 Quick Start Guide - Digi2U AI Swarm Deployment

## Prerequisites Checklist ✅

Before you begin, ensure you have:

- [ ] **Synology NAS** with DSM 7.x
- [ ] **Docker/Container Manager** installed from Package Center
- [ ] **Root/SSH access** to your NAS
- [ ] **Domain name** pointing to your NAS (e.g., `nas.example.org`)
- [ ] **Port 80 & 443** accessible for Let's Encrypt validation

## 30-Minute Deployment 🕐

### Step 1: Prepare Environment (5 minutes)
```bash
# SSH into your Synology NAS as root
ssh root@your-nas-ip

# Navigate to the deployment directory
cd /volume1/docker
git clone <this-repository> || scp -r Synology_Deployment_Blueprint_Digi2U/ root@your-nas:/volume1/docker/
cd Synology_Deployment_Blueprint_Digi2U
```

### Step 2: Configure Secrets (5 minutes)
```bash
# Copy and edit environment variables
cp .env.template .env
nano .env

# ⚠️ CRITICAL: Update these values in .env:
# - All passwords (search for CHANGE_ME)
# - Domain name (nas.example.org → your-domain)
# - API keys (when you obtain them)
# - Email/SMTP settings
```

### Step 3: Deploy Infrastructure (10 minutes)
```bash
# Run the automated deployment
sudo ./deploy.sh

# Wait for containers to initialize
# The script will show status updates
```

### Step 4: Configure Reverse Proxy (5 minutes)
1. Open **DSM Control Panel** → **Login Portal** → **Advanced** → **Reverse Proxy**
2. Create entries for each service using `reverse_proxy_config.md`
3. Configure **Let's Encrypt** certificates in **Control Panel** → **Security** → **Certificate**

### Step 5: Verify Deployment (5 minutes)
```bash
# Check all containers are running
docker ps

# Test service endpoints
curl -I https://pgadmin.your-domain.org
curl -I https://n8n.your-domain.org
curl -I https://crm.your-domain.org
curl -I https://grafana.your-domain.org
```

## Immediate Post-Deployment Tasks 📋

### Security (URGENT - Do First!)
1. **Change Admin Passwords**: Log into each service and change default admin passwords
2. **Enable MFA**: Set up 2FA for all admin accounts
3. **Review Firewall**: Ensure only ports 80/443 are exposed to internet

### Configuration (High Priority)
1. **Import Workflows**: Load n8n workflows from `n8n_workflows.json`
2. **Setup Dashboards**: Import Grafana dashboards from `grafana_dashboards.json`
3. **Configure EspoCRM**: Set up grant pipeline stages and user accounts

### API Integration (Medium Priority)
1. **Government APIs**: Get API keys for Grants.gov, SAM.gov, USAspending.gov
2. **Notion Integration**: Configure Notion API tokens
3. **Email/Notifications**: Set up SMTP and Telegram alerts

## Service URLs & Default Credentials 🔐

| Service | URL | Default User | Default Password |
|---------|-----|--------------|------------------|
| pgAdmin | `https://pgadmin.your-domain.org` | `admin@nas.example.org` | Check `.env` |
| n8n | `https://n8n.your-domain.org` | `n8n_admin` | Check `.env` |
| EspoCRM | `https://crm.your-domain.org` | `espo_admin` | Check `.env` |
| Grafana | `https://grafana.your-domain.org` | `grafana_admin` | Check `.env` |

## Common Issues & Solutions 🔧

### Docker Services Not Starting
```bash
# Check Docker status
systemctl status docker

# Restart Docker
systemctl restart docker

# Rebuild containers
docker-compose down && docker-compose up -d
```

### SSL Certificate Issues
- Ensure ports 80/443 are open to internet
- Verify DNS points to your NAS
- Check Let's Encrypt logs in DSM

### Database Connection Errors
```bash
# Check PostgreSQL status
docker logs pg_digi2u

# Verify database connectivity
docker exec pg_digi2u pg_isready -U digi2u_admin
```

## Next Steps After Basic Setup ⏭️

1. **Configure Backup**: Run `./backup_config.sh` for automated backups
2. **Load Sample Data**: Database already includes sample grants and agents
3. **Configure Workflows**: Set up daily grant collection in n8n
4. **Create Dashboards**: Import and customize Grafana dashboards
5. **Train Users**: Set up accounts and train staff on CRM usage

## Support Resources 📚

- **Full Documentation**: `DEPLOYMENT_REPORT.md`
- **Reverse Proxy Setup**: `reverse_proxy_config.md`
- **Backup Configuration**: Run `./backup_config.sh`
- **Architecture**: `README_Synology_Deployment_Blueprint.md`

## Emergency Contacts 🆘

- **System Status**: Check Grafana dashboards
- **Logs**: `/var/log/digi2u_backup.log` and `docker logs <container>`
- **Backup/Restore**: Scripts in `/volume1/docker/scripts/`

---

## Success Criteria ✅

Your deployment is successful when:

- [ ] All 4 services accessible via HTTPS
- [ ] PostgreSQL contains sample data (check pgAdmin)
- [ ] n8n can execute test workflows
- [ ] EspoCRM shows grant pipeline interface
- [ ] Grafana displays system metrics
- [ ] Email/Telegram notifications work (if configured)

## What's Included Out-of-the-Box 📦

- **10 AI Agents**: Pre-configured in database
- **Sample Data**: 4 grant opportunities, 2 applications, tasks, documents, KPIs
- **Automated Workflows**: Daily grant collection (needs API keys)
- **Monitoring**: System performance and grants funnel dashboards
- **Security**: HTTPS, encrypted backups, audit logs
- **Backup System**: Daily automated backups with 30-day retention

---

**🎉 Congratulations! Your Digi2U AI Swarm is now operational!**

For detailed configuration and advanced features, see `DEPLOYMENT_REPORT.md`.