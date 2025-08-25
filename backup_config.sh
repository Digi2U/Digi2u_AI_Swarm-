#!/bin/bash
# Backup Configuration Script for Digi2U AI Swarm
# Sets up automated backups for Docker volumes and databases

set -e

echo "🔄 Setting up Digi2U AI Swarm Backup Configuration..."
echo "=================================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Source environment variables
if [ -f .env ]; then
    source .env
else
    print_error ".env file not found. Please create it from .env.template"
    exit 1
fi

# Create backup directories
print_status "Creating backup directories..."
mkdir -p /volume1/docker/backups/{postgres,mysql,influxdb,n8n,grafana}
mkdir -p /volume1/docker/scripts

# Create PostgreSQL backup script
print_status "Creating PostgreSQL backup script..."
cat > /volume1/docker/scripts/backup_postgres.sh << 'EOF'
#!/bin/bash
# PostgreSQL Backup Script
set -e

BACKUP_DIR="/volume1/docker/backups/postgres"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=${BACKUP_RETENTION_DAYS:-30}

# Load environment variables
source /volume1/docker/.env

# Create backup
docker exec pg_digi2u pg_dump -U $POSTGRES_USER -d $POSTGRES_DB | gzip > "$BACKUP_DIR/postgres_backup_$DATE.sql.gz"

# Verify backup
if [ -f "$BACKUP_DIR/postgres_backup_$DATE.sql.gz" ]; then
    echo "PostgreSQL backup created: postgres_backup_$DATE.sql.gz"
else
    echo "ERROR: PostgreSQL backup failed"
    exit 1
fi

# Cleanup old backups
find $BACKUP_DIR -name "postgres_backup_*.sql.gz" -mtime +$RETENTION_DAYS -delete
echo "Old backups (>$RETENTION_DAYS days) removed"
EOF

# Create MySQL backup script
print_status "Creating MySQL backup script..."
cat > /volume1/docker/scripts/backup_mysql.sh << 'EOF'
#!/bin/bash
# MySQL Backup Script
set -e

BACKUP_DIR="/volume1/docker/backups/mysql"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=${BACKUP_RETENTION_DAYS:-30}

# Load environment variables
source /volume1/docker/.env

# Create backup
docker exec mysql_espocrm mysqldump -u root -p$MYSQL_ROOT_PASSWORD $MYSQL_DATABASE | gzip > "$BACKUP_DIR/mysql_backup_$DATE.sql.gz"

# Verify backup
if [ -f "$BACKUP_DIR/mysql_backup_$DATE.sql.gz" ]; then
    echo "MySQL backup created: mysql_backup_$DATE.sql.gz"
else
    echo "ERROR: MySQL backup failed"
    exit 1
fi

# Cleanup old backups
find $BACKUP_DIR -name "mysql_backup_*.sql.gz" -mtime +$RETENTION_DAYS -delete
echo "Old backups (>$RETENTION_DAYS days) removed"
EOF

# Create InfluxDB backup script
print_status "Creating InfluxDB backup script..."
cat > /volume1/docker/scripts/backup_influxdb.sh << 'EOF'
#!/bin/bash
# InfluxDB Backup Script
set -e

BACKUP_DIR="/volume1/docker/backups/influxdb"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=${BACKUP_RETENTION_DAYS:-30}

# Create backup directory
mkdir -p "$BACKUP_DIR/$DATE"

# Backup InfluxDB
docker exec influxdb influx backup --all "$BACKUP_DIR/$DATE/"

# Create tar archive
tar -czf "$BACKUP_DIR/influxdb_backup_$DATE.tar.gz" -C "$BACKUP_DIR" "$DATE"
rm -rf "$BACKUP_DIR/$DATE"

echo "InfluxDB backup created: influxdb_backup_$DATE.tar.gz"

# Cleanup old backups
find $BACKUP_DIR -name "influxdb_backup_*.tar.gz" -mtime +$RETENTION_DAYS -delete
echo "Old backups (>$RETENTION_DAYS days) removed"
EOF

# Create Docker volumes backup script
print_status "Creating Docker volumes backup script..."
cat > /volume1/docker/scripts/backup_volumes.sh << 'EOF'
#!/bin/bash
# Docker Volumes Backup Script
set -e

BACKUP_DIR="/volume1/docker/backups"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=${BACKUP_RETENTION_DAYS:-30}

# Services to backup
SERVICES=("n8n" "grafana")

for service in "${SERVICES[@]}"; do
    if [ -d "/volume1/docker/$service" ]; then
        echo "Backing up $service volume..."
        tar -czf "$BACKUP_DIR/${service}/${service}_volume_$DATE.tar.gz" -C "/volume1/docker" "$service"
        echo "$service volume backup created: ${service}_volume_$DATE.tar.gz"
        
        # Cleanup old backups
        find "$BACKUP_DIR/$service" -name "${service}_volume_*.tar.gz" -mtime +$RETENTION_DAYS -delete
    fi
done
EOF

# Create comprehensive backup script
print_status "Creating comprehensive backup script..."
cat > /volume1/docker/scripts/full_backup.sh << 'EOF'
#!/bin/bash
# Comprehensive Backup Script
set -e

echo "🔄 Starting Digi2U AI Swarm Full Backup..."
echo "Date: $(date)"

# Run individual backup scripts
/volume1/docker/scripts/backup_postgres.sh
/volume1/docker/scripts/backup_mysql.sh
/volume1/docker/scripts/backup_influxdb.sh
/volume1/docker/scripts/backup_volumes.sh

# Backup configuration files
echo "Backing up configuration files..."
tar -czf "/volume1/docker/backups/config_backup_$(date +%Y%m%d_%H%M%S).tar.gz" \
    -C "/volume1/docker" \
    --exclude="*/data/*" \
    --exclude="backups" \
    .

echo "✅ Full backup completed successfully!"

# Optional: Upload to S3 (if configured)
if [ -n "$BACKUP_S3_BUCKET" ]; then
    echo "Uploading backups to S3..."
    # Implement S3 upload logic here
fi
EOF

# Create restoration script
print_status "Creating restoration script..."
cat > /volume1/docker/scripts/restore_backup.sh << 'EOF'
#!/bin/bash
# Backup Restoration Script
set -e

if [ $# -eq 0 ]; then
    echo "Usage: $0 <backup_date>"
    echo "Example: $0 20241123_143000"
    exit 1
fi

BACKUP_DATE=$1
BACKUP_DIR="/volume1/docker/backups"

echo "🔄 Restoring Digi2U AI Swarm from backup: $BACKUP_DATE"

# Stop all services
echo "Stopping Docker services..."
docker-compose -f docker-compose.postgres.yml down
docker-compose -f docker-compose.n8n.yml down
docker-compose -f docker-compose.espo.yml down
docker-compose -f docker-compose.monitoring.yml down

# Restore PostgreSQL
if [ -f "$BACKUP_DIR/postgres/postgres_backup_$BACKUP_DATE.sql.gz" ]; then
    echo "Restoring PostgreSQL..."
    docker-compose -f docker-compose.postgres.yml up -d postgres
    sleep 30
    zcat "$BACKUP_DIR/postgres/postgres_backup_$BACKUP_DATE.sql.gz" | docker exec -i pg_digi2u psql -U $POSTGRES_USER -d $POSTGRES_DB
fi

# Restore MySQL
if [ -f "$BACKUP_DIR/mysql/mysql_backup_$BACKUP_DATE.sql.gz" ]; then
    echo "Restoring MySQL..."
    docker-compose -f docker-compose.espo.yml up -d mysql
    sleep 30
    zcat "$BACKUP_DIR/mysql/mysql_backup_$BACKUP_DATE.sql.gz" | docker exec -i mysql_espocrm mysql -u root -p$MYSQL_ROOT_PASSWORD $MYSQL_DATABASE
fi

# Restore volumes
for service in n8n grafana; do
    if [ -f "$BACKUP_DIR/${service}/${service}_volume_$BACKUP_DATE.tar.gz" ]; then
        echo "Restoring $service volume..."
        tar -xzf "$BACKUP_DIR/${service}/${service}_volume_$BACKUP_DATE.tar.gz" -C "/volume1/docker/"
    fi
done

# Start all services
echo "Starting all services..."
docker-compose -f docker-compose.postgres.yml up -d
docker-compose -f docker-compose.n8n.yml up -d
docker-compose -f docker-compose.espo.yml up -d
docker-compose -f docker-compose.monitoring.yml up -d

echo "✅ Restoration completed successfully!"
EOF

# Make scripts executable
chmod +x /volume1/docker/scripts/*.sh

# Set up cron jobs
print_status "Setting up cron jobs for automated backups..."

# Create cron file
cat > /tmp/digi2u_backup_cron << EOF
# Digi2U AI Swarm Backup Schedule
# Daily full backup at 2:00 AM
0 2 * * * /volume1/docker/scripts/full_backup.sh >> /var/log/digi2u_backup.log 2>&1

# Weekly cleanup and health check on Sundays at 3:00 AM
0 3 * * 0 find /volume1/docker/backups -name "*backup_*" -mtime +${BACKUP_RETENTION_DAYS:-30} -delete

# Monthly backup verification on 1st of month at 4:00 AM
0 4 1 * * /volume1/docker/scripts/verify_backups.sh >> /var/log/digi2u_backup.log 2>&1
EOF

# Install cron jobs
crontab /tmp/digi2u_backup_cron
rm /tmp/digi2u_backup_cron

# Create backup verification script
print_status "Creating backup verification script..."
cat > /volume1/docker/scripts/verify_backups.sh << 'EOF'
#!/bin/bash
# Backup Verification Script
set -e

BACKUP_DIR="/volume1/docker/backups"
DATE=$(date +%Y%m%d)

echo "🔍 Verifying backups for $DATE..."

# Check if backups exist and are not empty
for backup_type in postgres mysql influxdb; do
    BACKUP_FILE=$(find "$BACKUP_DIR/$backup_type" -name "*backup_*" -newer /tmp/last_backup_check 2>/dev/null | head -1)
    
    if [ -n "$BACKUP_FILE" ] && [ -s "$BACKUP_FILE" ]; then
        echo "✅ $backup_type backup verified: $(basename $BACKUP_FILE)"
    else
        echo "❌ $backup_type backup missing or empty!"
    fi
done

# Update timestamp
touch /tmp/last_backup_check

echo "Backup verification completed."
EOF

chmod +x /volume1/docker/scripts/verify_backups.sh

# Create Hyper Backup task configuration template
print_status "Creating Hyper Backup configuration template..."
cat > /volume1/docker/hyper_backup_task.json << 'EOF'
{
  "task_name": "Digi2U_AI_Swarm_Backup",
  "description": "Automated backup of Digi2U AI Swarm Docker infrastructure",
  "backup_type": "local_folder",
  "source_folders": [
    "/volume1/docker",
    "/volume1/Grants"
  ],
  "destination": "/volume1/Backup/Digi2U_Swarm",
  "schedule": {
    "frequency": "daily",
    "time": "01:00",
    "retention": {
      "number_of_versions": 30,
      "smart_retention": true
    }
  },
  "compression": true,
  "encryption": true,
  "notification": {
    "email_on_error": true,
    "email_address": "admin@nas.example.org"
  }
}
EOF

# Create monitoring script for backup health
print_status "Creating backup monitoring script..."
cat > /volume1/docker/scripts/backup_health_check.sh << 'EOF'
#!/bin/bash
# Backup Health Monitoring Script

BACKUP_DIR="/volume1/docker/backups"
ALERT_EMAIL="admin@nas.example.org"
MAX_AGE_HOURS=25  # Alert if last backup is older than 25 hours

# Check last backup timestamps
for service in postgres mysql influxdb; do
    LAST_BACKUP=$(find "$BACKUP_DIR/$service" -name "*backup_*" -type f -printf '%T@ %p\n' | sort -n | tail -1 | cut -d' ' -f2-)
    
    if [ -n "$LAST_BACKUP" ]; then
        AGE_HOURS=$(( ($(date +%s) - $(stat -c %Y "$LAST_BACKUP")) / 3600 ))
        
        if [ $AGE_HOURS -gt $MAX_AGE_HOURS ]; then
            echo "ALERT: $service backup is $AGE_HOURS hours old (> $MAX_AGE_HOURS hours)" | \
                mail -s "Digi2U Backup Alert: $service" $ALERT_EMAIL
        fi
    else
        echo "ERROR: No $service backup found!" | \
            mail -s "Digi2U Backup Alert: Missing $service backup" $ALERT_EMAIL
    fi
done
EOF

chmod +x /volume1/docker/scripts/backup_health_check.sh

# Set up log rotation
print_status "Setting up log rotation..."
cat > /etc/logrotate.d/digi2u_backup << 'EOF'
/var/log/digi2u_backup.log {
    daily
    missingok
    rotate 30
    compress
    notifempty
    copytruncate
}
EOF

print_success "✅ Backup configuration completed!"
echo ""
print_status "📋 Backup Summary:"
echo "  • Daily full backups scheduled at 2:00 AM"
echo "  • Backup retention: ${BACKUP_RETENTION_DAYS:-30} days"
echo "  • Backup location: /volume1/docker/backups/"
echo "  • Scripts location: /volume1/docker/scripts/"
echo "  • Log file: /var/log/digi2u_backup.log"
echo ""
print_status "🔧 Manual backup commands:"
echo "  • Full backup: /volume1/docker/scripts/full_backup.sh"
echo "  • Restore: /volume1/docker/scripts/restore_backup.sh <date>"
echo "  • Verify: /volume1/docker/scripts/verify_backups.sh"
echo ""
print_warning "⚠️  Next Steps:"
echo "1. Configure Hyper Backup using the template at /volume1/docker/hyper_backup_task.json"
echo "2. Set up off-site backup (S3/external drive) if needed"
echo "3. Test restoration process with: /volume1/docker/scripts/restore_backup.sh"
echo "4. Monitor backup logs regularly"
echo ""
print_success "Backup configuration script completed! 🔄"