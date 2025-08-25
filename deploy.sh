#!/bin/bash
# Digi2U AI Swarm Deployment Script for Synology DSM
# Run this script on your Synology NAS via SSH

set -e

echo "🚀 Digi2U AI Swarm - Synology Deployment Starting..."
echo "=============================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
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

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   print_error "This script must be run as root (use sudo)"
   exit 1
fi

# Verify we're on Synology
if [ ! -f /etc.defaults/synoinfo.conf ]; then
    print_error "This script is designed for Synology DSM"
    exit 1
fi

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Container Manager from Package Center"
    exit 1
fi

# Check if Docker Compose is available
if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    print_error "Docker Compose is not available"
    exit 1
fi

# Set up directory structure
print_status "Setting up directory structure..."
mkdir -p /volume1/docker/{postgres/{data,init},pgadmin,mysql,espocrm,n8n,influxdb,telegraf,grafana}
mkdir -p /volume1/Grants/{Compliance,Applications,Templates,Reports}

# Copy initialization files
print_status "Copying database initialization files..."
cp supabase_schema.sql /volume1/docker/postgres/init/01-schema.sql
cp seed_data.sql /volume1/docker/postgres/init/02-seed.sql
cp telegraf.conf /volume1/docker/telegraf/telegraf.conf

# Set proper permissions
print_status "Setting permissions..."
chmod -R 755 /volume1/docker
chown -R root:root /volume1/docker

# Check if .env exists
if [ ! -f .env ]; then
    print_warning ".env file not found. Copying from template..."
    cp .env.template .env
    print_warning "IMPORTANT: Edit .env file with your actual credentials before continuing!"
    read -p "Press Enter after you've edited the .env file..."
fi

# Function to deploy a stack
deploy_stack() {
    local stack_name=$1
    local compose_file=$2
    
    print_status "Deploying $stack_name..."
    
    if docker-compose -f $compose_file up -d; then
        print_success "$stack_name deployed successfully"
    else
        print_error "Failed to deploy $stack_name"
        return 1
    fi
    
    # Wait for services to be ready
    print_status "Waiting for $stack_name services to be ready..."
    sleep 10
}

# Create Docker network
print_status "Creating Docker network..."
docker network create core_net 2>/dev/null || print_warning "Network core_net already exists"

# Deploy stacks in order
print_status "Starting deployment of all stacks..."

# 1. Deploy PostgreSQL + pgAdmin
deploy_stack "PostgreSQL + pgAdmin" "docker-compose.postgres.yml"

# Wait for PostgreSQL to be fully ready
print_status "Waiting for PostgreSQL to be ready for connections..."
sleep 30

# 2. Deploy n8n
deploy_stack "n8n Workflow Automation" "docker-compose.n8n.yml"

# 3. Deploy EspoCRM + MySQL
deploy_stack "EspoCRM + MySQL" "docker-compose.espo.yml"

# 4. Deploy Monitoring Stack
deploy_stack "Grafana + InfluxDB + Telegraf" "docker-compose.monitoring.yml"

# Check service health
print_status "Checking service health..."
echo ""
print_status "Service Status:"
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Display access URLs
echo ""
print_success "🎉 Deployment Complete!"
echo ""
print_status "📋 Service Access URLs (configure these in Synology Reverse Proxy):"
echo "  • pgAdmin:  http://YOUR_NAS_IP:8081"
echo "  • n8n:      http://YOUR_NAS_IP:5678"
echo "  • EspoCRM:  http://YOUR_NAS_IP:8082"
echo "  • Grafana:  http://YOUR_NAS_IP:3000"
echo ""
print_status "🔐 Default Credentials (check your .env file for actual values):"
echo "  • pgAdmin: admin@nas.example.org"
echo "  • n8n: n8n_admin"
echo "  • EspoCRM: espo_admin"
echo "  • Grafana: grafana_admin"
echo ""
print_warning "⚠️  Next Steps:"
echo "1. Configure Synology Reverse Proxy for HTTPS access"
echo "2. Set up Let's Encrypt certificates"
echo "3. Configure n8n workflows for grant data collection"
echo "4. Set up Grafana dashboards"
echo "5. Configure EspoCRM modules and pipelines"
echo "6. Set up Hyper Backup for data protection"
echo ""
print_status "📚 Check README_Synology_Deployment_Blueprint.md for detailed configuration steps"
echo ""
print_success "Deployment script completed! 🚀"