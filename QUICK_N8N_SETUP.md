# ⚡ Quick n8n Setup - Your Workflow is Ready!

**Your Workflow URL:** http://192.168.1.152:8080/workflow/yUt3bz7cAEmLf8tT

## 🚀 5-Minute Setup

### Step 1: Open Your Workflow
Click this link: **http://192.168.1.152:8080/workflow/yUt3bz7cAEmLf8tT**

### Step 2: Configure Database Connection
1. **Click** any PostgreSQL node (the purple database icons)
2. **Credentials** → "Create New Credential"
3. **Enter your database details**:
   ```
   Name: PostgreSQL Digi2U
   Host: 192.168.1.152
   Database: grants_management
   User: grants_admin
   Password: GrantsDB2024!
   Port: 5432
   ```
4. **Test** the connection
5. **Save** the credential

### Step 3: Apply Credential to All Database Nodes
Your workflow has 3 PostgreSQL nodes that need this credential:
- "Insert to Database" 
- "Log High Fit Discovery"
- "Daily Summary Stats"

For each one:
1. Click the node
2. Select "PostgreSQL Digi2U" from the credential dropdown

### Step 4: Test the Workflow
1. **Click** the "Execute Workflow" button (▶️ play icon)
2. **Watch** the nodes turn green as they complete
3. **Check results** by clicking on nodes to see their output

### Step 5: Activate Daily Collection
1. **Toggle** the workflow activation switch (top right)
2. **Status** should show "Active"
3. **Schedule**: Will run automatically daily at 6 AM

## ✅ Success Check

After testing, verify in your PostgreSQL database:
```sql
SELECT COUNT(*) FROM digi2u_swarm.opportunities;
SELECT COUNT(*) FROM digi2u_swarm.activity_log;
```

You should see new grant opportunities and activity log entries!

## 🎯 What Happens Next

Your AI Swarm will now:
- **Collect grants daily** from government APIs
- **Score opportunities** 1-100 for organizational fit  
- **Log high-value discoveries** (≥70 score)
- **Track all activity** in the database

**Your automated grant discovery system is now LIVE!** 🚀

---

For detailed setup: See `N8N_WORKFLOW_SETUP_GUIDE.md`
For database schema: Run `complete_schema_setup.sql`