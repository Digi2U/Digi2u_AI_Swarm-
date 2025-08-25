# 🚀 LAUNCH INSTRUCTIONS - Digi2U AI Swarm

## Phase 1: Database Setup (Execute Now)

### 1. Connect to PostgreSQL
1. Open your pgAdmin at `http://192.168.1.152:8081` (or your configured port)
2. Login with your credentials:
   - Email: `grants_admin` (or your configured email)
   - Password: `GrantsDB2024!` (or your configured password)

### 2. Execute Schema Setup
1. Right-click on your `grants_management` database → Query Tool
2. Open the file: `complete_schema_setup.sql`
3. Execute the entire script (Ctrl+Shift+Enter or F5)
4. Verify success by checking the output messages:
   - "Schema setup complete! Agents created: 10"
   - "Sample opportunities created: 3"

## Phase 2: n8n Workflow Import

### 1. Access n8n
- URL: `http://192.168.1.152:8080/`
- Login with your configured credentials

### 2. Import Grant Collection Workflow
1. In n8n, click "Add workflow" → "Import from file"
2. Select: `n8n_grant_collection_workflow.json`
3. The workflow will load with all nodes configured

### 3. Configure Credentials
You need to set up these credentials in n8n:

#### PostgreSQL Connection:
- **Name:** `PostgreSQL Digi2U`
- **Host:** `192.168.1.152` (your PostgreSQL container IP)
- **Database:** `grants_management`
- **User:** `grants_admin`
- **Password:** `GrantsDB2024!`
- **Port:** `5432`

#### Slack Integration (Optional):
- **Name:** `Digi2U Slack`
- **Access Token:** Your Slack Bot Token
- **Channels:** Create `#grants-alerts` and `#grants-daily`

### 4. Test the Workflow
1. Click "Execute Workflow" to run manually
2. Check each node for successful execution
3. Verify data appears in your PostgreSQL database

## Phase 3: Automated Scheduling

### 1. Activate the Workflow
- Toggle the workflow to "Active" status
- The cron trigger will run daily at 6 AM

### 2. Monitor Performance
Check these locations for activity:
- **n8n Executions**: Workflow run history
- **PostgreSQL**: `digi2u_swarm.opportunities` table for new grants
- **Activity Log**: `digi2u_swarm.activity_log` for system events

## Phase 4: Verify AI Swarm Agents

### 1. Check Agents Table
Execute this query in PostgreSQL:
```sql
SELECT agent_name, role, status FROM digi2u_swarm.agents ORDER BY agent_name;
```

Expected output: 10 active agents including:
- Orchestrator (Exec Dir / Routes work)
- Grant_Radar (Grant Opportunity Finder)
- Quality_Reviewer (Grant Opportunity Analyzer)
- Strategy_Advisor (Strategic Planning & Alignment)
- Proposal_Writer (Grant Application Creator)
- And 5 more specialized agents...

### 2. Test Sample Data
Execute this query to see sample opportunities:
```sql
SELECT opportunity_title, source, fit_score, funding_amount, deadline 
FROM digi2u_swarm.opportunities 
ORDER BY fit_score DESC;
```

## Phase 5: Next Steps (After Verification)

### 1. Deploy Remaining Services
Once the core AI Swarm is running, deploy:
```bash
# From your Synology SSH or Docker Compose
cd /volume1/docker/digi2u
docker-compose -f docker-compose.espo.yml up -d
docker-compose -f docker-compose.monitoring.yml up -d
```

### 2. Configure Reverse Proxy
Set up HTTPS access in DSM:
- Control Panel → Login Portal → Advanced → Reverse Proxy
- Add entries for: n8n, pgadmin, espocrm, grafana

### 3. Set Up Notifications
Configure Slack/Teams/Email notifications in n8n for:
- High-fit grant discoveries (≥70 score)
- Daily collection summaries
- System errors and alerts

## 🏃‍♂️ QUICK START CHECKLIST

- [ ] Execute `complete_schema_setup.sql` in PostgreSQL
- [ ] Import `n8n_grant_collection_workflow.json` into n8n
- [ ] Configure PostgreSQL credentials in n8n
- [ ] Test workflow execution manually
- [ ] Activate workflow for daily automation
- [ ] Verify 10 AI agents are created in database
- [ ] Check sample opportunities are loaded
- [ ] Monitor first automated run (next 6 AM)

## 🔍 Troubleshooting

### Database Connection Issues:
```sql
-- Test connection from n8n
SELECT current_database(), current_user, version();
```

### Workflow Execution Errors:
- Check n8n execution log for specific error messages
- Verify PostgreSQL container is running
- Confirm credential configuration matches database settings

### API Rate Limits:
- Government APIs may have rate limits
- Workflow includes 30-second timeouts
- Failed API calls will log errors but not stop the workflow

## 📊 Success Metrics

After 24 hours, you should see:
- New opportunities in the database
- Activity log entries from Grant_Radar agent  
- Slack notifications for high-fit grants (if configured)
- Daily summary statistics

**The Digi2U AI Swarm is now LIVE and collecting grants automatically!** 🎯