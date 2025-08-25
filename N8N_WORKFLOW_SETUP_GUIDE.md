# 🔄 n8n Workflow Setup Guide - Digi2U AI Swarm

Complete step-by-step instructions for importing and configuring the automated grant collection workflow.

## 📋 Prerequisites

Before starting, ensure you have:
- ✅ n8n running at `http://192.168.1.152:8080/`
- ✅ PostgreSQL database with schema installed
- ✅ Database credentials ready

## Phase 1: Access n8n Interface

### 1. Open n8n
1. Navigate to: `http://192.168.1.152:8080/`
2. Login with your n8n credentials
3. You should see the n8n dashboard

### 2. Initial Setup (if first time)
If this is your first time using n8n:
1. **Create Account**: Set up owner account with email/password
2. **Skip Surveys**: You can skip the usage surveys
3. **Main Dashboard**: You'll see "Create your first workflow"

## Phase 2: Import the Workflow

### 1. Import Workflow File
1. **Click**: "New" dropdown → "Import from File" 
2. **Select File**: Choose `n8n_grant_collection_workflow.json` from your project folder
3. **Upload**: The workflow will load with all nodes visible

### 2. Verify Workflow Import
You should see these nodes connected:
- **Daily at 6 AM** (Cron Trigger)
- **Fetch Grants.gov** (HTTP Request)
- **Fetch SAM.gov** (HTTP Request) 
- **Fetch USAspending.gov** (HTTP Request)
- **AI Fit Scorer** (Code Node)
- **Insert to Database** (PostgreSQL)
- **High Fit Filter** (IF Node)
- **Log High Fit Discovery** (PostgreSQL)
- **Slack Alert** (Slack - Optional)
- **Daily Summary Stats** (PostgreSQL)
- **Daily Slack Summary** (Slack - Optional)

## Phase 3: Configure Database Credentials

### 1. Create PostgreSQL Credential
1. **Click**: Any PostgreSQL node (e.g., "Insert to Database")
2. **Credentials**: Click "Create New" next to credentials dropdown
3. **Fill in Details**:
   ```
   Name: PostgreSQL Digi2U
   Host: 192.168.1.152 (or your PostgreSQL container IP)
   Database: grants_management
   User: grants_admin
   Password: GrantsDB2024!
   Port: 5432
   SSL Mode: disable (for local development)
   ```
4. **Test Connection**: Click "Test" to verify connection
5. **Save**: Click "Save" when connection succeeds

### 2. Apply Credential to All PostgreSQL Nodes
The workflow has 3 PostgreSQL nodes that need this credential:
1. **Insert to Database**
2. **Log High Fit Discovery** 
3. **Daily Summary Stats**

For each node:
1. Click the node
2. In the "Credential for PostgreSQL" dropdown, select "PostgreSQL Digi2U"
3. The credential will be applied

## Phase 4: Configure API Access (Optional)

### Government APIs
The workflow is configured to work with public APIs, but some may require registration:

#### 1. Grants.gov API
- **Current**: Uses public search endpoint
- **Optional**: Register at [grants.gov](https://www.grants.gov) for higher rate limits
- **Configuration**: If you get an API key, add it to the HTTP Request headers

#### 2. SAM.gov API
- **Current**: Uses public opportunities endpoint  
- **Optional**: Register at [sam.gov](https://sam.gov) for API key
- **Configuration**: Add API key to query parameters if needed

#### 3. USAspending.gov API
- **Current**: Uses public spending data API
- **No Registration**: This API is fully public

## Phase 5: Configure Notifications (Optional)

### Slack Integration
If you want Slack notifications for grant discoveries:

#### 1. Create Slack Bot
1. Go to [api.slack.com](https://api.slack.com/apps)
2. Click "Create New App" → "From scratch"
3. Name: "Digi2U Grant Bot"
4. Select your workspace

#### 2. Configure Bot Permissions
1. **OAuth & Permissions** → **Scopes**
2. Add these Bot Token Scopes:
   - `chat:write`
   - `channels:read`
3. **Install App** to your workspace
4. Copy the **Bot User OAuth Token**

#### 3. Create Slack Credential in n8n
1. Click any Slack node in the workflow
2. **Credentials** → "Create New"
3. **Access Token**: Paste your Bot User OAuth Token
4. **Test**: Send a test message
5. **Save**: When test succeeds

#### 4. Create Slack Channels
In your Slack workspace, create:
- `#grants-alerts` (for high-fit discoveries)
- `#grants-daily` (for daily summaries)

### Alternative: Disable Slack Nodes
If you don't want Slack notifications:
1. **Right-click** each Slack node
2. **Select**: "Disable"
3. The nodes will be grayed out and won't execute

## Phase 6: Test the Workflow

### 1. Manual Test Run
1. **Click**: "Execute Workflow" button (play icon)
2. **Watch Progress**: Each node will show green checkmarks as it completes
3. **Check Results**: Click nodes to see their output data

### 2. Expected Results
After successful execution:
- **API Calls**: Should fetch opportunities from government sources
- **AI Scoring**: Opportunities scored 20-100 based on fit
- **Database Insert**: New records in `digi2u_swarm.opportunities` table
- **High Fit Filter**: Opportunities ≥70 score trigger notifications
- **Activity Log**: Events logged in `digi2u_swarm.activity_log`

### 3. Verify Database Data
Run this query in PostgreSQL to check results:
```sql
SELECT 
    opportunity_title, 
    source, 
    fit_score, 
    funding_amount, 
    deadline,
    created_at
FROM digi2u_swarm.opportunities 
ORDER BY created_at DESC 
LIMIT 10;
```

## Phase 7: Activate Automated Scheduling

### 1. Enable the Workflow
1. **Toggle Switch**: Click the workflow activation toggle (top right)
2. **Status**: Should show "Active" with green indicator
3. **Cron Schedule**: Will run daily at 6:00 AM

### 2. Monitor Executions
1. **Executions Panel**: Click "Executions" in left sidebar
2. **View History**: See all workflow runs (manual and scheduled)
3. **Debug Issues**: Click failed executions to see error details

## Phase 8: Customize and Optimize

### 1. Adjust Fit Scoring Algorithm
In the "AI Fit Scorer" code node, you can modify:
- **Keywords**: Add/remove keywords that indicate good fit
- **Scoring Weights**: Adjust point values for different criteria
- **Funding Thresholds**: Change funding amount bonuses

### 2. Modify Schedule
In the "Daily at 6 AM" cron node:
- **Change Time**: Adjust the hour (0-23)
- **Change Frequency**: Daily, weekly, or custom intervals
- **Multiple Schedules**: Add multiple cron triggers for different times

### 3. Add More Data Sources
You can extend the workflow by:
- Adding more HTTP Request nodes for additional APIs
- Including foundation grant databases
- Connecting to other government data sources

## 🔍 Troubleshooting

### Common Issues and Solutions

#### Database Connection Failed
```
Error: Connection failed
```
**Solution**: 
- Verify PostgreSQL container is running
- Check IP address and port
- Confirm credentials match your database setup

#### API Rate Limits
```
Error: Too many requests
```
**Solution**:
- Reduce collection frequency
- Add delays between API calls
- Register for official API keys

#### No Data in Database
**Check**:
1. Workflow executed successfully
2. API responses contain data
3. Database schema is properly installed
4. Insert queries are not failing

#### Scoring Issues
If fit scores seem wrong:
1. Review the keyword lists in AI Fit Scorer
2. Check if opportunity descriptions are being processed
3. Adjust scoring algorithm weights

## 📊 Performance Monitoring

### Expected Performance
- **Execution Time**: 2-5 minutes per run
- **Opportunities Collected**: 50-200 per day
- **High-Fit Discoveries**: 5-15 opportunities ≥70 score
- **Database Growth**: ~1-5MB per month

### Monitoring Tools
1. **n8n Executions**: Built-in workflow monitoring
2. **PostgreSQL Logs**: Database performance and errors
3. **Synology Resource Monitor**: System resource usage

## ✅ Success Checklist

- [ ] Workflow imported successfully
- [ ] PostgreSQL credential configured and tested
- [ ] Manual test execution completed
- [ ] Data appears in database
- [ ] Slack notifications working (if enabled)
- [ ] Workflow activated for daily runs
- [ ] First scheduled execution successful
- [ ] Monitoring and alerting configured

## 🎯 Next Steps

Once your workflow is running smoothly:
1. **Deploy EspoCRM** for grant pipeline management
2. **Set up Grafana** for dashboard visualization  
3. **Configure backup systems** for data protection
4. **Train your team** on the new system

Your **Digi2U AI Swarm** grant collection system is now fully operational! 🚀