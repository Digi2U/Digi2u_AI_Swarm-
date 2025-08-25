# Claude Pro Rollout Pack — Synology NAS

Use these prompts to drive a safe, auditable rollout with Claude. Paste each as a separate message.

## 1) Pre‑flight Checklist
**Prompt:**  
You are my senior IT project manager. Validate Synology DSM rollout readiness using the following checklist. Identify gaps and produce a remediation plan with owners and dates. Checklist: networking (static IP, DNS, NTP), TLS certificates (Let’s Encrypt), Btrfs + snapshots, groups & MFA, backups destination, firewall rules, and change window.

## 2) Compose File Review
**Prompt:**  
Review these docker-compose files for security and reliability. Propose improvements (healthchecks, resource limits, non-root users, backup strategy, secrets management). Files: docker-compose.postgres.yml, docker-compose.n8n.yml, docker-compose.espo.yml, docker-compose.monitoring.yml. Output a diff‑style patch.

## 3) Secrets Plan
**Prompt:**  
Draft a secrets management plan for DSM + Docker (env files, Synology password vault, rotation schedule, .env template, onboarding flow). Include a table of secrets with owners and rotation periods.

## 4) Reverse Proxy and Certificates
**Prompt:**  
Generate a step-by-step procedure to publish pgAdmin, n8n, CRM, Grafana behind Synology Reverse Proxy with HTTPS, HSTS, and access controls (IP allowlist for pgAdmin). Include rollback steps.

## 5) CRM Field Mapping
**Prompt:**  
Design the CRM schema and pipelines for a nonprofit grants program: Contacts, Organizations, Opportunities, Projects (Applications), Tasks, Documents, KPIs. Provide field lists, validation rules, user roles, and example automations.

## 6) Monitoring Playbook
**Prompt:**  
Create Grafana dashboard definitions for: NAS health, user activity, grants funnel, upcoming deadlines. Provide exact queries and panel descriptions. Assume InfluxDB/Telegraf + Postgres datasources.

## 7) Cutover Plan
**Prompt:**  
Author a go-live playbook with backout plan: freeze window, backups, smoke tests for each service, user acceptance, and Day‑2 operations (patching, backups, log review). Time-box to 4 hours.
