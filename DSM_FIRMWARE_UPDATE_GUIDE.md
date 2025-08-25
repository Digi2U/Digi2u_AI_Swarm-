# DSM Firmware Update Guide for Digi2U AI Swarm

## Overview

You have DSM 7.2.8-72806 firmware for the DS1823xs+ model. This guide helps you safely update your Synology NAS while preserving your Digi2U AI Swarm deployment.

## ⚠️ Pre-Update Checklist (CRITICAL)

Before applying any firmware update, you **MUST** complete these steps:

### 1. Backup Your Digi2U AI Swarm
```bash
# SSH into your NAS
ssh root@your-nas-ip

# Navigate to deployment directory
cd /volume1/docker/Synology_Deployment_Blueprint_Digi2U

# Run comprehensive backup
sudo ./backup_config.sh
sudo /volume1/docker/scripts/full_backup.sh

# Verify backups were created
ls -la /volume1/docker/backups/
```

### 2. Export Docker Containers (Optional but Recommended)
```bash
# Create container export directory
mkdir -p /volume1/docker/exports

# Export all running containers
docker export pg_digi2u > /volume1/docker/exports/pg_digi2u.tar
docker export n8n > /volume1/docker/exports/n8n.tar
docker export espocrm > /volume1/docker/exports/espocrm.tar
docker export mysql_espocrm > /volume1/docker/exports/mysql_espocrm.tar
docker export grafana > /volume1/docker/exports/grafana.tar
docker export influxdb > /volume1/docker/exports/influxdb.tar
docker export telegraf > /volume1/docker/exports/telegraf.tar
```

### 3. Document Current System State
```bash
# Record current DSM version
cat /etc.defaults/VERSION

# Record current Docker version
docker --version

# Record running containers
docker ps > /volume1/docker/pre_update_containers.txt

# Record Docker images
docker images > /volume1/docker/pre_update_images.txt

# Test all service endpoints
curl -I http://localhost:8081 > /volume1/docker/pre_update_endpoints.txt
curl -I http://localhost:5678 >> /volume1/docker/pre_update_endpoints.txt
curl -I http://localhost:8082 >> /volume1/docker/pre_update_endpoints.txt
curl -I http://localhost:3000 >> /volume1/docker/pre_update_endpoints.txt
```

## 📦 DSM Firmware Update Process

### Method 1: Web Interface (Recommended)
1. **Access DSM Control Panel**
   - Open web browser: `https://your-nas-ip:5001`
   - Login as admin

2. **Upload Firmware**
   - Go to **Control Panel** → **Update & Restore** → **DSM Update**
   - Click **Manual DSM Update**
   - Upload your `DSM_DS1823xs+_72806.pat` file
   - Follow the update wizard

### Method 2: Command Line (Advanced Users)
```bash
# Copy firmware to NAS temp directory
scp DSM_DS1823xs+_72806.pat root@your-nas-ip:/tmp/

# SSH into NAS
ssh root@your-nas-ip

# Apply firmware update
/usr/syno/bin/synoupgrade --patch /tmp/DSM_DS1823xs+_72806.pat

# System will reboot automatically
```

## 🔄 Post-Update Recovery Steps

After the firmware update and system reboot:

### 1. Verify System Status
```bash
# Check DSM version
cat /etc.defaults/VERSION

# Verify Docker is running
systemctl status docker

# Check if Container Manager is still installed
synopkg status ContainerManager
```

### 2. Restore Digi2U AI Swarm
```bash
# Navigate to deployment directory
cd /volume1/docker/Synology_Deployment_Blueprint_Digi2U

# Check if Docker Compose files are intact
ls -la docker-compose*.yml

# Recreate Docker network (may be needed)
docker network create core_net 2>/dev/null || echo "Network exists"

# Restart all services
docker-compose -f docker-compose.postgres.yml up -d
docker-compose -f docker-compose.n8n.yml up -d
docker-compose -f docker-compose.espo.yml up -d
docker-compose -f docker-compose.monitoring.yml up -d

# Wait for services to initialize
sleep 30

# Verify all containers are running
docker ps
```

### 3. Test Service Functionality
```bash
# Test database connectivity
docker exec pg_digi2u pg_isready -U digi2u_admin -d digi2u_swarm

# Test service endpoints
curl -I http://localhost:8081  # pgAdmin
curl -I http://localhost:5678  # n8n
curl -I http://localhost:8082  # EspoCRM
curl -I http://localhost:3000  # Grafana

# Check container logs for errors
docker logs pg_digi2u
docker logs n8n
docker logs espocrm
docker logs grafana
```

## 🚨 Troubleshooting Common Issues

### Container Manager Missing
If Container Manager was uninstalled during update:
1. Go to **Package Center**
2. Install **Container Manager**
3. Restart Docker: `systemctl restart docker`
4. Recreate containers using the deployment script

### Docker Networks Reset
```bash
# Recreate core network
docker network create core_net

# Restart all compose stacks
cd /volume1/docker/Synology_Deployment_Blueprint_Digi2U
docker-compose -f docker-compose.postgres.yml down
docker-compose -f docker-compose.n8n.yml down
docker-compose -f docker-compose.espo.yml down
docker-compose -f docker-compose.monitoring.yml down

# Wait 10 seconds
sleep 10

# Bring all services back up
docker-compose -f docker-compose.postgres.yml up -d
docker-compose -f docker-compose.n8n.yml up -d
docker-compose -f docker-compose.espo.yml up -d
docker-compose -f docker-compose.monitoring.yml up -d
```

### Database Corruption
If PostgreSQL fails to start:
```bash
# Check logs
docker logs pg_digi2u

# If data corruption detected, restore from backup
cd /volume1/docker/scripts
./restore_backup.sh YYYYMMDD_HHMMSS

# Replace YYYYMMDD_HHMMSS with your backup date
```

### Reverse Proxy Configuration Lost
If HTTPS access is broken:
1. Reconfigure reverse proxy in DSM Control Panel
2. Use the guide: `reverse_proxy_config.md`
3. Reapply SSL certificates if needed

## 📋 Post-Update Verification Checklist

- [ ] DSM updated to 7.2.8-72806
- [ ] Container Manager installed and running
- [ ] All 7 Docker containers running
- [ ] Database connections working
- [ ] All service endpoints responding
- [ ] HTTPS reverse proxy working
- [ ] n8n workflows executing
- [ ] Grafana dashboards displaying data
- [ ] EspoCRM accessible
- [ ] Backup system functioning

## 🔄 Recovery from Complete Failure

If the update completely breaks your setup:

### Full System Restore
```bash
# Reinstall from deployment script
cd /volume1/docker/Synology_Deployment_Blueprint_Digi2U
sudo ./deploy.sh

# Restore data from backups
cd /volume1/docker/scripts
./restore_backup.sh LATEST_BACKUP_DATE

# Reconfigure reverse proxy
# Follow reverse_proxy_config.md

# Reimport workflows and dashboards
# Use n8n_workflows.json and grafana_dashboards.json
```

## 📞 Support Information

### Log Locations After Update
- **DSM Update Log**: `/var/log/synoupgrade.log`
- **Docker Logs**: `docker logs <container_name>`
- **System Logs**: `/var/log/messages`
- **Backup Logs**: `/var/log/digi2u_backup.log`

### Emergency Contacts
- Document your system administrator contact info
- Keep backup restoration procedures handy
- Have alternative access method to NAS (physical console)

## 🎯 Best Practices for Future Updates

1. **Always backup before updates**
2. **Test updates on non-production systems first**
3. **Schedule updates during maintenance windows**
4. **Keep multiple backup copies**
5. **Document any custom configurations**
6. **Verify all services after updates**

---

## Summary

Your DSM 7.2.8-72806 firmware is a stable release that should be compatible with your Digi2U AI Swarm deployment. The key is to:

1. **Backup everything first**
2. **Apply the update carefully**
3. **Verify all services work after update**
4. **Have recovery plan ready**

The backup and restoration scripts provided with your deployment will help ensure a smooth update process.

**⚠️ Remember: Never update firmware without current backups of your data and configurations!**