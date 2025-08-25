-- Complete Digi2U AI Swarm Database Setup
-- Execute this in PostgreSQL (pgAdmin or psql)

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- Create schemas
CREATE SCHEMA IF NOT EXISTS digi2u_swarm;
SET search_path TO digi2u_swarm, public;

-- Agents table
CREATE TABLE IF NOT EXISTS agents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    agent_name VARCHAR(100) NOT NULL UNIQUE,
    role VARCHAR(100) NOT NULL,
    system_prompt TEXT,
    inputs TEXT,
    outputs TEXT,
    handoffs TEXT,
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Opportunities table (Grant Radar feeds)
CREATE TABLE IF NOT EXISTS opportunities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    opportunity_title VARCHAR(500) NOT NULL,
    source VARCHAR(100) NOT NULL, -- 'Grants.gov', 'SAM.gov', 'USAspending'
    opportunity_number VARCHAR(100),
    agency VARCHAR(200),
    deadline DATE,
    fit_score INTEGER CHECK (fit_score >= 0 AND fit_score <= 100),
    status VARCHAR(50) DEFAULT 'discovered',
    owner_agent_id UUID REFERENCES agents(id),
    eligibility_summary TEXT,
    funding_amount DECIMAL(15,2),
    description TEXT,
    url VARCHAR(1000),
    tags TEXT[],
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Applications table
CREATE TABLE IF NOT EXISTS applications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    opportunity_id UUID REFERENCES opportunities(id),
    application_title VARCHAR(500) NOT NULL,
    status VARCHAR(50) DEFAULT 'draft',
    deadline DATE,
    assigned_agent_id UUID REFERENCES agents(id),
    progress INTEGER DEFAULT 0 CHECK (progress >= 0 AND progress <= 100),
    budget_amount DECIMAL(15,2),
    narrative_draft TEXT,
    submission_date DATE,
    award_amount DECIMAL(15,2),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Tasks table (for project management)
CREATE TABLE IF NOT EXISTS tasks (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    application_id UUID REFERENCES applications(id),
    task_name VARCHAR(300) NOT NULL,
    description TEXT,
    assigned_agent_id UUID REFERENCES agents(id),
    status VARCHAR(50) DEFAULT 'pending',
    priority VARCHAR(20) DEFAULT 'medium',
    deadline DATE,
    completed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Documents table (Data Room)
CREATE TABLE IF NOT EXISTS documents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    application_id UUID REFERENCES applications(id),
    document_name VARCHAR(300) NOT NULL,
    document_type VARCHAR(100),
    file_path VARCHAR(1000),
    synology_path VARCHAR(1000),
    file_size BIGINT,
    mime_type VARCHAR(100),
    upload_agent_id UUID REFERENCES agents(id),
    status VARCHAR(50) DEFAULT 'draft',
    version INTEGER DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- KPIs table (Impact & Evaluation)
CREATE TABLE IF NOT EXISTS kpis (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    application_id UUID REFERENCES applications(id),
    kpi_name VARCHAR(200) NOT NULL,
    kpi_category VARCHAR(100),
    target_value DECIMAL(15,2),
    actual_value DECIMAL(15,2),
    measurement_date DATE,
    status VARCHAR(50) DEFAULT 'tracking',
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Activity log for tracking system events
CREATE TABLE IF NOT EXISTS activity_log (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    agent_id UUID REFERENCES agents(id),
    activity_type VARCHAR(100),
    entity_type VARCHAR(50),
    entity_id UUID,
    description TEXT,
    metadata JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Partnerships table
CREATE TABLE IF NOT EXISTS partnerships (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    partner_organization VARCHAR(300) NOT NULL,
    contact_name VARCHAR(200),
    contact_email VARCHAR(200),
    partnership_type VARCHAR(100),
    status VARCHAR(50) DEFAULT 'prospect',
    application_id UUID REFERENCES applications(id),
    mou_signed_date DATE,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_opportunities_deadline ON opportunities(deadline);
CREATE INDEX IF NOT EXISTS idx_opportunities_status ON opportunities(status);
CREATE INDEX IF NOT EXISTS idx_opportunities_fit_score ON opportunities(fit_score DESC);
CREATE INDEX IF NOT EXISTS idx_opportunities_source ON opportunities(source);
CREATE INDEX IF NOT EXISTS idx_applications_status ON applications(status);
CREATE INDEX IF NOT EXISTS idx_applications_deadline ON applications(deadline);
CREATE INDEX IF NOT EXISTS idx_tasks_status ON tasks(status);
CREATE INDEX IF NOT EXISTS idx_tasks_deadline ON tasks(deadline);
CREATE INDEX IF NOT EXISTS idx_documents_application_id ON documents(application_id);
CREATE INDEX IF NOT EXISTS idx_kpis_application_id ON kpis(application_id);
CREATE INDEX IF NOT EXISTS idx_activity_log_created_at ON activity_log(created_at);

-- Create views for Grafana dashboards
CREATE OR REPLACE VIEW vw_opportunities_daily AS
SELECT 
    DATE(created_at) as date,
    COUNT(*) as new_opportunities,
    AVG(fit_score) as avg_fit_score,
    COUNT(*) FILTER (WHERE fit_score >= 80) as high_fit_opportunities
FROM opportunities 
WHERE created_at >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE(created_at)
ORDER BY date;

CREATE OR REPLACE VIEW vw_applications_status_counts AS
SELECT 
    status,
    COUNT(*) as count,
    AVG(progress) as avg_progress,
    SUM(budget_amount) as total_budget
FROM applications 
GROUP BY status;

CREATE OR REPLACE VIEW vw_deadlines_next_30d AS
SELECT 
    'opportunity' as type,
    opportunity_title as title,
    deadline,
    status,
    EXTRACT(DAY FROM deadline - CURRENT_DATE) as days_remaining
FROM opportunities 
WHERE deadline BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '30 days'
UNION ALL
SELECT 
    'application' as type,
    application_title as title,
    deadline,
    status,
    EXTRACT(DAY FROM deadline - CURRENT_DATE) as days_remaining
FROM applications 
WHERE deadline BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '30 days'
ORDER BY deadline;

-- Create updated_at triggers
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Drop existing triggers to avoid conflicts
DROP TRIGGER IF EXISTS update_agents_updated_at ON agents;
DROP TRIGGER IF EXISTS update_opportunities_updated_at ON opportunities;
DROP TRIGGER IF EXISTS update_applications_updated_at ON applications;
DROP TRIGGER IF EXISTS update_tasks_updated_at ON tasks;
DROP TRIGGER IF EXISTS update_documents_updated_at ON documents;
DROP TRIGGER IF EXISTS update_kpis_updated_at ON kpis;
DROP TRIGGER IF EXISTS update_partnerships_updated_at ON partnerships;

-- Create triggers
CREATE TRIGGER update_agents_updated_at BEFORE UPDATE ON agents
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_opportunities_updated_at BEFORE UPDATE ON opportunities
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_applications_updated_at BEFORE UPDATE ON applications
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tasks_updated_at BEFORE UPDATE ON tasks
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_documents_updated_at BEFORE UPDATE ON documents
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_kpis_updated_at BEFORE UPDATE ON kpis
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_partnerships_updated_at ON partnerships
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert the 10 AI Swarm Agents
INSERT INTO agents (agent_name, role, system_prompt, inputs, outputs, handoffs) VALUES
('Orchestrator', 'Exec Dir / Routes work', 'Routes work, sets priorities, enforces deadlines, maintains Kanban.', 'All other agents', 'Task assignments, deadlines', 'All agents'),
('Grant_Radar', 'Grant Opportunity Finder', 'Daily scrapes Grants.gov, SAM.gov, USAspending.gov. Filters by keywords, deadlines, funding amounts. Scores fit 1-100.', 'API feeds, search criteria', 'Opportunity records with fit scores', 'Quality_Reviewer, Orchestrator'),
('Quality_Reviewer', 'Grant Opportunity Analyzer', 'Reviews Grant_Radar findings. Checks eligibility, funding fit, strategic alignment. Rejects poor fits, elevates good ones.', 'Raw opportunities from Grant_Radar', 'Qualified opportunities', 'Strategy_Advisor, Orchestrator'),
('Strategy_Advisor', 'Strategic Planning & Alignment', 'Evaluates opportunities against organizational goals, partnership needs, capacity constraints. Recommends go/no-go decisions.', 'Qualified opportunities, organizational priorities', 'Strategic recommendations', 'Proposal_Writer, Partnership_Coordinator'),
('Proposal_Writer', 'Grant Application Creator', 'Drafts narratives, budgets, logic models. Ensures compliance with funder requirements. Manages version control and deadlines.', 'Opportunity details, organizational data', 'Draft applications, budget documents', 'Document_Manager, Compliance_Officer'),
('Document_Manager', 'Data Room & File Management', 'Organizes all application materials. Maintains version control. Syncs with Synology Drive. Ensures document completeness.', 'Application materials, file requirements', 'Organized document packages', 'Compliance_Officer, Orchestrator'),
('Partnership_Coordinator', 'Partner & Stakeholder Management', 'Identifies and manages partnerships. Coordinates with external organizations. Manages MOUs and collaboration agreements.', 'Partnership requirements, contact databases', 'Partnership agreements, contact records', 'Proposal_Writer, Communication_Hub'),
('Compliance_Officer', 'Regulatory & Reporting Compliance', 'Ensures applications meet all requirements. Manages post-award reporting. Tracks compliance deadlines and deliverables.', 'Funder requirements, application drafts', 'Compliance reports, requirement checklists', 'Financial_Analyst, Communication_Hub'),
('Financial_Analyst', 'Budget & Financial Management', 'Creates detailed budgets. Tracks spending against awards. Manages financial reporting. Ensures cost-effectiveness.', 'Funding amounts, organizational costs', 'Budget spreadsheets, financial reports', 'Compliance_Officer, Impact_Evaluator'),
('Impact_Evaluator', 'Performance & Impact Assessment', 'Tracks KPIs and outcomes. Measures grant impact. Creates evaluation reports. Identifies lessons learned.', 'Project data, performance metrics', 'Impact reports, KPI dashboards', 'Communication_Hub, Orchestrator')
ON CONFLICT (agent_name) DO NOTHING;

-- Create some sample opportunities for testing
INSERT INTO opportunities (opportunity_title, source, opportunity_number, agency, deadline, fit_score, funding_amount, description, url, tags) VALUES
('STEM Education Innovation Grant', 'Grants.gov', 'ED-STEM-2024-001', 'Department of Education', CURRENT_DATE + INTERVAL '45 days', 85, 250000.00, 'Funding for innovative STEM education programs in underserved communities', 'https://grants.gov/example1', ARRAY['education', 'STEM', 'innovation']),
('Community Technology Access Program', 'Grants.gov', 'NTIA-CTAP-2024-002', 'NTIA', CURRENT_DATE + INTERVAL '60 days', 78, 500000.00, 'Digital equity and broadband access initiatives', 'https://grants.gov/example2', ARRAY['technology', 'digital-equity', 'broadband']),
('Rural Development Initiative', 'USAspending.gov', 'USDA-RD-2024-003', 'USDA', CURRENT_DATE + INTERVAL '30 days', 72, 150000.00, 'Economic development programs for rural communities', 'https://usaspending.gov/example3', ARRAY['rural', 'economic-development'])
ON CONFLICT DO NOTHING;

-- Grant necessary permissions
GRANT USAGE ON SCHEMA digi2u_swarm TO postgres;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA digi2u_swarm TO postgres;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA digi2u_swarm TO postgres;

-- Create a user for n8n if needed
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'n8n_user') THEN
        CREATE ROLE n8n_user WITH LOGIN PASSWORD 'n8n_secure_2024!';
    END IF;
END
$$;

GRANT USAGE ON SCHEMA digi2u_swarm TO n8n_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA digi2u_swarm TO n8n_user;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA digi2u_swarm TO n8n_user;

-- Verify setup
SELECT 'Schema setup complete! Agents created: ' || COUNT(*) as status FROM agents;
SELECT 'Sample opportunities created: ' || COUNT(*) as status FROM opportunities;

-- Show all tables created
SELECT schemaname, tablename FROM pg_tables WHERE schemaname = 'digi2u_swarm' ORDER BY tablename;