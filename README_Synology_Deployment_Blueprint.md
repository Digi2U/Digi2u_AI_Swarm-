# Synology Deployment Blueprint — Digi2U “AI Swarm” Backend

Audience: IT admin. Target platform: Synology DSM 7.x on Btrfs, Docker/Container Manager enabled.  
Goal: Use Synology NAS as the core backend (files + databases + CRM + monitoring) to run the AI Swarm, Notion sync, and grants “Salesforce‑like” pipeline.

---

## 0) Prereqs & Sizing
- **DSM**: Update to latest DSM 7.x (Control Panel → Update & Restore).
- **Storage**: Btrfs volume, snapshots enabled. Suggested: RAID1/5 with SSD cache if media-heavy.
- **Network**: Static LAN IP, DNS, NTP set. Optional VLANs (Mgmt / Staff / IoT).
- **Certificates**: Control Panel → Security → Certificate → **Add** → Let’s Encrypt for `nas.example.org`.
- **Admin**: Create an **admin group**, disable default `admin`, enforce **MFA**.

---

## 1) Core Services (install in order)
1. **Synology Drive Server** (Package Center)  
   - Create **Team Folders**: `/Grants`, `/Programs`, `/Finance`, `/Media`, `/Board`, `/HR`  
   - Enable **Versioning** and **Recycle Bin**.
2. **Directory & Access**  
   - Option A: **Synology Directory Server (LDAP)** → create groups: `Admins`, `Staff`, `Interns`, `Board`  
   - Option B: Join existing **Active Directory**.  
   - Map folder **permissions** to groups (read/write by need). Enforce **2FA**.
3. **Log Center + Audit**  
   - Log Center → **Enable File Auditing** (SMB/AFP) and **System Event** logs.  
   - Create log **archive** policy (rotate @ 5GB) and **alerts** for failed logins.
4. **Active Insight** (Package Center)  
   - Monitor NAS health, performance, and unusual activity across sites.
5. **Reverse Proxy** (Control Panel → Login Portal → Advanced → Reverse Proxy)  
   - Create entries for: `pgadmin`, `n8n`, `crm`, `grafana` (ports map to Docker services).  
   - Force **HTTPS**, HSTS, TLS 1.2+.
6. **Container Manager (Docker)**  
   - Enable registry and compose. Create `/volume1/docker` for persistent stacks.

---

## 2) Data Layer (AI Swarm DB)
Deploy **PostgreSQL + pgAdmin** via Docker (see `docker-compose.postgres.yml`).  
- Apply your existing **supabase_schema.sql** to Postgres.  
- Network: internal Docker network `core_net` only; expose pgAdmin via reverse proxy.

**Security**: change all credentials in `.env` (never commit real creds).

---

## 3) Workflow Orchestrator
Deploy **n8n** (see `docker-compose.n8n.yml`).  
- Use for daily Grant Radar fetch → normalize → Postgres insert.  
- Add Notion + CRM credentials (environment variables).  
- Publish n8n at `https://n8n.nas.example.org` via reverse proxy.

---

## 4) CRM (Salesforce‑like)
Option: **EspoCRM** (lightweight, flexible) + **MySQL** (compose: `docker-compose.espo.yml`).  
- Modules: Contacts, Accounts (Organizations), Opportunities (Grants), Projects, Tasks, Documents (link to Synology Drive paths).  
- Pipelines: “Grants” with stages (Discover → Eligible → Drafting → Submitted → Awarded → Reporting).  
- Users sync: create via LDAP or local accounts; use **Roles** for permissions.

(Alternative: SuiteCRM/Dolibarr/Odoo; swap the compose accordingly.)

---

## 5) Monitoring & Dashboards
- **Grafana + InfluxDB + Telegraf** (see `docker-compose.monitoring.yml`).  
- Telegraf inputs: `prometheus`, `disk`, `cpu`, `net`, `tail` for NAS logs if needed.  
- Dashboards:  
  - *User Activity*: logins per user, file ops counts (from Log Center export via telegraf `tail/json` or n8n sync).  
  - *Grant Ops*: count of new grants/day (from Postgres), app status funnel, deadlines calendar.  
- Optional Security: Deploy **Wazuh** or **FleetDM (osquery)** on a separate server if NAS is underpowered.

---

## 6) Backup & DR
- **Hyper Backup** to: external USB, remote NAS, or Backblaze B2/S3.  
- Include Docker volumes (bind mounts under `/volume1/docker/...`).  
- Schedule nightly backups; test restores quarterly.  
- Enable **Snapshot Replication** for shared folders (RPO: hourly) and set retention.

---

## 7) Security Hardening Checklist
- ✅ Disable default `admin`. Create named admins.  
- ✅ MFA for all users with elevated access.  
- ✅ Firewall rules: allow only 80/443 from LAN/WAN as needed; block Docker ports from WAN.  
- ✅ Auto Block: enable IP autoblock on repeated login failures.  
- ✅ SMB signing and minimum SMB2.  
- ✅ Encrypted shared folders for HR/Finance.  
- ✅ Set **Data Loss Prevention** rules in CRM (export restrictions).  
- ✅ Regular DSM & package updates.

---

## 8) Field Mapping (CRM ↔ AI Swarm ↔ Notion)
- **Opportunities (CRM)** ↔ `opportunities` table in Postgres (AI Swarm).  
- **Applications (CRM Projects)** ↔ `applications` + `tasks` tables.  
- **Documents**: store on Synology Drive; link path/URL in CRM and in Notion Data Room.  
- **KPIs**: Notion Impact DB ↔ Postgres KPIs view; Grafana reads Postgres for dashboards.

---

## 9) Rollout Order (do in sequence)
1) DSM updates, certificates, static IP, MFA, firewall.  
2) Create shared folders & permissions.  
3) Install Drive Server, Log Center, Active Insight.  
4) Configure reverse proxy + HTTPS.  
5) Bring up Postgres + pgAdmin. Load schema.  
6) Bring up n8n; create Grant Radar flow; test.  
7) Bring up CRM; configure modules, roles, pipelines; import seed data.  
8) Bring up Grafana/InfluxDB/Telegraf; import dashboards.  
9) Hyper Backup & snapshot policies.  
10) Staff onboarding: Drive client, CRM accounts, Notion views.

---

## 10) Maintenance
- Weekly: review failed logins, update packages, check backups.  
- Monthly: review access list, rotate secrets, export KPI reports.  
- Quarterly: restore test, audit user activity, performance tune DB.
