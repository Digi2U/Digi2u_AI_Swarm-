-- Seed data for Digi2U AI Swarm
-- Execute this after running supabase_schema.sql

SET search_path TO digi2u_swarm, public;

-- Insert AI Swarm Agents
INSERT INTO agents (agent_name, role, system_prompt, inputs, outputs, handoffs) VALUES
('Orchestrator', 'Exec Dir / Routes work', 'Routes work, sets priorities, enforces deadlines, maintains Kanban.', 'All other agents', 'Task assignments, deadlines', 'All agents'),
('Grant Radar', 'Discovery', 'Polls grant sources daily, scores fit, publishes calendar.', 'Grants.gov, USAspending, SAM.gov', 'Grant list + scores', 'Eligibility Analyst'),
('Eligibility Analyst', 'Scoring', 'Parses NOFO/FOA, outputs Fit Score with flags.', 'Grant Radar opportunities', 'Fit Score, eligibility summary', 'Orchestrator'),
('Application Drafter', 'Drafting', 'Builds narratives, timelines, logic models, SF-424.', 'Eligibility + Orchestrator tasks', 'Draft proposals', 'Budget & Compliance'),
('Budget & Compliance', 'Finance', 'Builds 2 CFR budget, validates costs, budget narrative.', 'Application Drafter', 'Budget files', 'Data Room, Ops PM'),
('Data Room', 'Document Vault', 'Tracks compliance docs, IRS letter, bylaws, SAM, W-9.', 'Board/Finance/Admin uploads', 'Doc package', 'Ops PM'),
('Impact & Evaluation', 'KPIs/Reports', 'Generates KPIs, surveys, dashboards, reports.', 'Program outcomes', 'Impact reports', 'Stewardship'),
('Stewardship & Comms', 'Comms', 'Thank-yous, press blurbs, social, reporting windows.', 'Impact reports', 'Public/partner comms', 'Partnerships'),
('Partnerships', 'Collaboration', 'Finds partners, drafts outreach + MOUs.', 'Stewardship, community intel', 'MOUs, outreach emails', 'Orchestrator'),
('Ops PM', 'Project Management', 'Drives each app to submission, QA, RACI/RAID tracking.', 'All agents', 'Submission-ready apps', 'Funders');

-- Sample opportunities (to be updated by Grant Radar agent)
INSERT INTO opportunities (opportunity_title, source, opportunity_number, agency, deadline, fit_score, status, funding_amount, description, tags) VALUES
('AI for Social Good Research Program', 'NSF.gov', 'NSF-24-123', 'National Science Foundation', '2024-12-15', 85, 'eligible', 500000, 'Funding for AI research projects that address social challenges and promote equity.', ARRAY['AI', 'Social Good', 'Research']),
('Community Development Block Grant', 'HUD.gov', 'HUD-24-456', 'Department of Housing and Urban Development', '2024-11-30', 75, 'eligible', 250000, 'Support for community development projects in underserved areas.', ARRAY['Community Development', 'Housing', 'Urban']),
('STEM Education Innovation Grant', 'ED.gov', 'ED-24-789', 'Department of Education', '2025-01-20', 90, 'drafting', 300000, 'Innovative approaches to STEM education and workforce development.', ARRAY['STEM', 'Education', 'Innovation']),
('Environmental Justice Small Grants', 'EPA.gov', 'EPA-24-101', 'Environmental Protection Agency', '2024-12-01', 70, 'discovered', 75000, 'Small grants to address environmental justice issues in communities.', ARRAY['Environment', 'Justice', 'Community']);

-- Sample applications
INSERT INTO applications (opportunity_id, application_title, status, deadline, progress, budget_amount, narrative_draft) VALUES
((SELECT id FROM opportunities WHERE opportunity_number = 'NSF-24-123'), 'AI-Powered Grant Management System', 'draft', '2024-12-15', 25, 485000, 'Initial concept for AI system to streamline nonprofit grant management...'),
((SELECT id FROM opportunities WHERE opportunity_number = 'ED-24-789'), 'Digital Equity in STEM Education', 'drafting', '2025-01-20', 60, 295000, 'Comprehensive program to address digital divide in STEM education...');

-- Sample tasks
INSERT INTO tasks (application_id, task_name, description, status, priority, deadline) VALUES
((SELECT id FROM applications WHERE application_title = 'AI-Powered Grant Management System'), 'Complete Project Narrative', 'Draft the main project narrative section', 'in_progress', 'high', '2024-11-15'),
((SELECT id FROM applications WHERE application_title = 'AI-Powered Grant Management System'), 'Budget Development', 'Develop detailed budget and justification', 'pending', 'high', '2024-11-20'),
((SELECT id FROM applications WHERE application_title = 'Digital Equity in STEM Education'), 'Literature Review', 'Complete literature review section', 'completed', 'medium', '2024-10-30'),
((SELECT id FROM applications WHERE application_title = 'Digital Equity in STEM Education'), 'Partnership Letters', 'Collect letters of support from partners', 'in_progress', 'medium', '2024-12-01');

-- Sample documents
INSERT INTO documents (application_id, document_name, document_type, synology_path, status) VALUES
((SELECT id FROM applications WHERE application_title = 'AI-Powered Grant Management System'), 'IRS Determination Letter', 'compliance', '/volume1/Grants/Compliance/IRS_501c3_Letter.pdf', 'approved'),
((SELECT id FROM applications WHERE application_title = 'AI-Powered Grant Management System'), 'Project Budget Spreadsheet', 'budget', '/volume1/Grants/NSF-24-123/Budget_v2.xlsx', 'draft'),
((SELECT id FROM applications WHERE application_title = 'Digital Equity in STEM Education'), 'Organization Bylaws', 'compliance', '/volume1/Grants/Compliance/Bylaws_2024.pdf', 'approved'),
((SELECT id FROM applications WHERE application_title = 'Digital Equity in STEM Education'), 'Evaluation Plan', 'technical', '/volume1/Grants/ED-24-789/Evaluation_Plan_v1.docx', 'review');

-- Sample KPIs
INSERT INTO kpis (application_id, kpi_name, kpi_category, target_value, actual_value, measurement_date, status) VALUES
((SELECT id FROM applications WHERE application_title = 'AI-Powered Grant Management System'), 'Grant Applications Processed', 'Efficiency', 100, 0, '2024-12-31', 'tracking'),
((SELECT id FROM applications WHERE application_title = 'AI-Powered Grant Management System'), 'Processing Time Reduction', 'Performance', 50, 0, '2024-12-31', 'tracking'),
((SELECT id FROM applications WHERE application_title = 'Digital Equity in STEM Education'), 'Students Reached', 'Impact', 500, 0, '2025-06-30', 'tracking'),
((SELECT id FROM applications WHERE application_title = 'Digital Equity in STEM Education'), 'Partner Organizations', 'Collaboration', 10, 3, '2024-12-31', 'on_track');

-- Sample partnerships
INSERT INTO partnerships (partner_organization, contact_name, contact_email, partnership_type, status, notes) VALUES
('Tech for Good Alliance', 'Sarah Johnson', 'sarah@techforgood.org', 'Implementation', 'active', 'Key technology partner for AI development'),
('Community College Consortium', 'Dr. Michael Chen', 'mchen@ccc.edu', 'Educational', 'negotiating', 'Partnership for STEM program delivery'),
('Urban Development Institute', 'Lisa Rodriguez', 'lrodriguez@udi.org', 'Research', 'prospect', 'Potential partner for community development grants'),
('Environmental Justice Network', 'James Wilson', 'jwilson@ejn.org', 'Advocacy', 'active', 'Partner for environmental justice initiatives');

-- Log sample activities
INSERT INTO activity_log (agent_id, activity_type, entity_type, entity_id, description) VALUES
((SELECT id FROM agents WHERE agent_name = 'Grant Radar'), 'discovery', 'opportunity', (SELECT id FROM opportunities WHERE opportunity_number = 'NSF-24-123'), 'Discovered new NSF AI for Social Good opportunity'),
((SELECT id FROM agents WHERE agent_name = 'Eligibility Analyst'), 'analysis', 'opportunity', (SELECT id FROM opportunities WHERE opportunity_number = 'NSF-24-123'), 'Completed eligibility analysis - Fit Score: 85'),
((SELECT id FROM agents WHERE agent_name = 'Application Drafter'), 'draft', 'application', (SELECT id FROM applications WHERE application_title = 'AI-Powered Grant Management System'), 'Started drafting project narrative'),
((SELECT id FROM agents WHERE agent_name = 'Orchestrator'), 'assignment', 'task', (SELECT id FROM tasks WHERE task_name = 'Complete Project Narrative'), 'Assigned narrative task to Application Drafter');

COMMIT;