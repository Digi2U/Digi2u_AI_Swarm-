# Synology Reverse Proxy Configuration

This guide shows how to configure Synology's built-in reverse proxy to provide HTTPS access to your Docker services.

## Prerequisites

1. **Domain Setup**: Ensure you have a domain (e.g., `nas.example.org`) pointing to your Synology NAS
2. **Let's Encrypt Certificate**: Configure Let's Encrypt certificate for your domain
3. **Docker Services Running**: All Docker containers should be running on their respective ports

## Step-by-Step Configuration

### 1. Access Reverse Proxy Settings

1. Open **DSM Control Panel**
2. Go to **Login Portal** → **Advanced** → **Reverse Proxy**
3. Click **Create**

### 2. Configure pgAdmin (Database Management)

**General Tab:**
- Description: `pgAdmin Database Management`
- Source:
  - Protocol: `HTTPS`
  - Hostname: `pgadmin.nas.example.org`
  - Port: `443`
- Destination:
  - Protocol: `HTTP`
  - Hostname: `localhost`
  - Port: `8081`

**Custom Header Tab:**
Add these headers:
```
WebSocket: true
```

**Advanced Tab:**
- Enable HSTS: ✓
- Enable HTTP/2: ✓

### 3. Configure n8n (Workflow Automation)

**General Tab:**
- Description: `n8n Workflow Automation`
- Source:
  - Protocol: `HTTPS`
  - Hostname: `n8n.nas.example.org`
  - Port: `443`
- Destination:
  - Protocol: `HTTP`
  - Hostname: `localhost`
  - Port: `5678`

**Custom Header Tab:**
```
WebSocket: true
X-Forwarded-Proto: https
X-Forwarded-For: $proxy_add_x_forwarded_for
```

### 4. Configure EspoCRM (Customer Relationship Management)

**General Tab:**
- Description: `EspoCRM`
- Source:
  - Protocol: `HTTPS`
  - Hostname: `crm.nas.example.org`
  - Port: `443`
- Destination:
  - Protocol: `HTTP`
  - Hostname: `localhost`
  - Port: `8082`

**Custom Header Tab:**
```
X-Forwarded-Proto: https
X-Forwarded-For: $proxy_add_x_forwarded_for
X-Real-IP: $remote_addr
```

### 5. Configure Grafana (Monitoring Dashboards)

**General Tab:**
- Description: `Grafana Monitoring`
- Source:
  - Protocol: `HTTPS`
  - Hostname: `grafana.nas.example.org`
  - Port: `443`
- Destination:
  - Protocol: `HTTP`
  - Hostname: `localhost`
  - Port: `3000`

**Custom Header Tab:**
```
WebSocket: true
X-Forwarded-Proto: https
X-Forwarded-For: $proxy_add_x_forwarded_for
```

## SSL/TLS Certificate Configuration

### Using Let's Encrypt (Recommended)

1. Go to **Control Panel** → **Security** → **Certificate**
2. Click **Add** → **Add a new certificate**
3. Select **Get a certificate from Let's Encrypt**
4. Fill in:
   - Domain name: `*.nas.example.org` (wildcard) or individual domains
   - Email: Your email address
5. Click **Apply**

### Configure Services to Use Certificate

1. In **Certificate** settings, click **Configure**
2. Assign the Let's Encrypt certificate to:
   - System default
   - All reverse proxy rules

## Security Headers Configuration

For enhanced security, add these custom headers to each reverse proxy rule:

```nginx
# Security Headers
X-Content-Type-Options: nosniff
X-Frame-Options: SAMEORIGIN
X-XSS-Protection: 1; mode=block
Referrer-Policy: strict-origin-when-cross-origin
Content-Security-Policy: default-src 'self' 'unsafe-inline' 'unsafe-eval' data: blob:
```

## Firewall Configuration

### DSM Firewall Rules

1. Go to **Control Panel** → **Security** → **Firewall**
2. Enable firewall if not already enabled
3. Create rules:

**Allow HTTPS (Port 443)**
- Source: All
- Protocol: TCP
- Destination Port: 443
- Action: Allow

**Allow HTTP (Port 80) - for redirect only**
- Source: All
- Protocol: TCP
- Destination Port: 80
- Action: Allow

**Block Docker Ports from WAN**
- Source: All (except local network)
- Protocol: TCP
- Destination Ports: 8081, 5678, 8082, 3000, 8086
- Action: Deny

## Testing Configuration

After setting up reverse proxy rules:

1. **Test HTTPS Access:**
   ```bash
   curl -I https://pgadmin.nas.example.org
   curl -I https://n8n.nas.example.org
   curl -I https://crm.nas.example.org
   curl -I https://grafana.nas.example.org
   ```

2. **Verify SSL Certificate:**
   ```bash
   openssl s_client -connect pgadmin.nas.example.org:443 -servername pgadmin.nas.example.org
   ```

3. **Check Security Headers:**
   Use tools like:
   - [SSL Labs SSL Test](https://www.ssllabs.com/ssltest/)
   - [Security Headers](https://securityheaders.com/)

## Troubleshooting

### Common Issues

1. **502 Bad Gateway**
   - Check if Docker containers are running
   - Verify port mappings in docker-compose files
   - Check Docker container logs

2. **SSL Certificate Issues**
   - Verify domain DNS pointing to your NAS
   - Check port 80 is accessible from internet (for Let's Encrypt validation)
   - Restart nginx: `sudo syno_poweroff_task -d nginx && sudo syno_poweroff_task -e nginx`

3. **WebSocket Issues (n8n/Grafana)**
   - Ensure WebSocket headers are configured
   - Check if WebSocket upgrade is working in browser developer tools

### Log Files

Monitor these logs for troubleshooting:
- **Nginx Access Logs:** `/var/log/nginx/access.log`
- **Nginx Error Logs:** `/var/log/nginx/error.log`
- **Docker Container Logs:** `docker logs <container_name>`

## Advanced Configuration

### Rate Limiting

To prevent abuse, configure rate limiting in DSM:

1. Go to **Control Panel** → **Security** → **Protection**
2. Enable **Auto Block**
3. Configure:
   - Login attempts: 5
   - Within: 5 minutes
   - Block for: 60 minutes

### Geographic Blocking

Consider using **Control Panel** → **Security** → **Protection** → **Geo IP Blocking** to restrict access by country if appropriate for your use case.

## Maintenance

### Regular Tasks

1. **Certificate Renewal:** Let's Encrypt certificates auto-renew, but monitor expiration
2. **Security Updates:** Keep DSM and packages updated
3. **Log Monitoring:** Regularly review access and error logs
4. **Backup Configuration:** Include reverse proxy settings in system backups

### Monitoring Reverse Proxy Health

Create a simple monitoring script:

```bash
#!/bin/bash
# Check reverse proxy endpoints
endpoints=(
  "https://pgadmin.nas.example.org"
  "https://n8n.nas.example.org"
  "https://crm.nas.example.org"
  "https://grafana.nas.example.org"
)

for endpoint in "${endpoints[@]}"; do
  if curl -f -s --max-time 10 "$endpoint" > /dev/null; then
    echo "✓ $endpoint is accessible"
  else
    echo "✗ $endpoint is not accessible"
  fi
done
```

Run this script regularly to ensure all services remain accessible.