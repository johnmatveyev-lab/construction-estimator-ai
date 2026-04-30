-- Construction Estimator AI - Initial PostgreSQL Schema
-- For Supabase deployment
-- PostgreSQL 14+

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "citext";

-- ══════════════════════════════════════════════════════════════════════════════
-- CORE TABLES
-- ══════════════════════════════════════════════════════════════════════════════

-- Users table
CREATE TABLE IF NOT EXISTS oe_users_user (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    email TEXT NOT NULL UNIQUE,
    hashed_password TEXT NOT NULL,
    full_name TEXT NOT NULL DEFAULT '',
    role TEXT NOT NULL DEFAULT 'editor',
    locale TEXT NOT NULL DEFAULT 'en',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    last_login_at TIMESTAMPTZ,
    password_changed_at TIMESTAMPTZ,
    metadata JSONB NOT NULL DEFAULT '{}',
    timezone TEXT NOT NULL DEFAULT 'UTC',
    measurement_system TEXT NOT NULL DEFAULT 'metric',
    paper_size TEXT NOT NULL DEFAULT 'A4',
    number_format TEXT NOT NULL DEFAULT '1.234,56',
    date_format TEXT NOT NULL DEFAULT 'DD.MM.YYYY',
    currency_code TEXT NOT NULL DEFAULT 'EUR'
);

CREATE INDEX IF NOT EXISTS ix_users_email ON oe_users_user (email);

-- API Keys table
CREATE TABLE IF NOT EXISTS oe_users_api_key (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    user_id UUID NOT NULL REFERENCES oe_users_user(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    key_hash TEXT NOT NULL UNIQUE,
    key_prefix TEXT NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    expires_at TIMESTAMPTZ,
    last_used_at TIMESTAMPTZ,
    permissions JSONB NOT NULL DEFAULT '[]'
);

CREATE INDEX IF NOT EXISTS ix_api_keys_user_id ON oe_users_api_key (user_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- PROJECTS
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_projects_project (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    org_id UUID NOT NULL,
    name TEXT NOT NULL,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'active',
    start_date DATE,
    end_date DATE,
    budget NUMERIC,
    currency_code TEXT NOT NULL DEFAULT 'EUR',
    location_text TEXT,
    latitude NUMERIC,
    longitude NUMERIC,
    owner_id UUID REFERENCES oe_users_user(id),
    metadata JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_projects_org_id ON oe_projects_project (org_id);
CREATE INDEX IF NOT EXISTS ix_projects_name ON oe_projects_project (name);

-- Project WBS (Work Breakdown Structure)
CREATE TABLE IF NOT EXISTS oe_projects_wbs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    parent_id UUID,
    code TEXT NOT NULL,
    name TEXT NOT NULL,
    level INTEGER NOT NULL DEFAULT 0,
    sort_order INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS ix_wbs_project_id ON oe_projects_wbs (project_id);

-- Project Milestones
CREATE TABLE IF NOT EXISTS oe_projects_milestone (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    date DATE NOT NULL,
    description TEXT,
    completed BOOLEAN NOT NULL DEFAULT FALSE,
    completed_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS ix_milestones_project_id ON oe_projects_milestone (project_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- TASKS
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_tasks_task (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    wbs_id UUID REFERENCES oe_projects_wbs(id),
    parent_id UUID,
    name TEXT NOT NULL,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'pending',
    priority TEXT NOT NULL DEFAULT 'medium',
    assigned_to UUID REFERENCES oe_users_user(id),
    start_date DATE,
    end_date DATE,
    estimated_hours NUMERIC,
    actual_hours NUMERIC,
    progress INTEGER NOT NULL DEFAULT 0,
    sort_order INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS ix_tasks_project_id ON oe_tasks_task (project_id);
CREATE INDEX IF NOT EXISTS ix_tasks_assigned_to ON oe_tasks_task (assigned_to);

-- ══════════════════════════════════════════════════════════════════════════════
-- DOCUMENTS
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_documents_document (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    file_path TEXT,
    file_type TEXT,
    file_size INTEGER,
    category TEXT,
    uploaded_by UUID REFERENCES oe_users_user(id),
    metadata JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_documents_project_id ON oe_documents_document (project_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- BOQ (Bill of Quantities)
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_boq_item (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    wbs_id UUID REFERENCES oe_projects_wbs(id),
    cost_category_id UUID,
    code TEXT NOT NULL,
    description TEXT NOT NULL,
    unit TEXT NOT NULL DEFAULT 'pcs',
    quantity NUMERIC NOT NULL DEFAULT 0,
    unit_price NUMERIC NOT NULL DEFAULT 0,
    total_price NUMERIC NOT NULL DEFAULT 0,
    sort_order INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS ix_boq_items_project_id ON oe_boq_item (project_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- CONTACTS
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_contacts_contact (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    org_id UUID NOT NULL,
    name TEXT NOT NULL,
    email TEXT,
    phone TEXT,
    company TEXT,
    address TEXT,
    notes TEXT,
    metadata JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_contacts_org_id ON oe_contacts_contact (org_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- BIM HUB
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_bim_hub_model (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    file_path TEXT,
    file_type TEXT,
    file_size INTEGER,
    version TEXT,
    uploaded_by UUID REFERENCES oe_users_user(id),
    metadata JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_bim_models_project_id ON oe_bim_hub_model (project_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- COSTS / CATALOG
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_costs_catalog (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    code TEXT NOT NULL,
    description TEXT NOT NULL,
    unit TEXT NOT NULL DEFAULT 'pcs',
    unit_price NUMERIC NOT NULL DEFAULT 0,
    category TEXT,
    source TEXT,
    country TEXT,
    language TEXT NOT NULL DEFAULT 'en',
    metadata JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_costs_catalog_code ON oe_costs_catalog (code);
CREATE INDEX IF NOT EXISTS ix_costs_catalog_category ON oe_costs_catalog (category);

CREATE TABLE IF NOT EXISTS oe_costs_category (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    name TEXT NOT NULL,
    parent_id UUID,
    code TEXT NOT NULL,
    sort_order INTEGER NOT NULL DEFAULT 0
);

-- ══════════════════════════════════════════════════════════════════════════════
-- TEAMS
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_teams_team (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    org_id UUID NOT NULL,
    name TEXT NOT NULL,
    description TEXT
);

CREATE TABLE IF NOT EXISTS oe_teams_membership (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    team_id UUID NOT NULL REFERENCES oe_teams_team(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES oe_users_user(id) ON DELETE CASCADE,
    role TEXT NOT NULL DEFAULT 'member'
);

CREATE INDEX IF NOT EXISTS ix_team_memberships_team_id ON oe_teams_membership (team_id);
CREATE INDEX IF NOT EXISTS ix_team_memberships_user_id ON oe_teams_membership (user_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- SCHEDULE
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_schedule_schedule (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    start_date DATE,
    end_date DATE,
    data JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_schedules_project_id ON oe_schedule_schedule (project_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- RISKS
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_risks_risk (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT,
    probability TEXT NOT NULL DEFAULT 'low',
    impact TEXT NOT NULL DEFAULT 'low',
    mitigation TEXT,
    status TEXT NOT NULL DEFAULT 'open',
    assigned_to UUID REFERENCES oe_users_user(id)
);

CREATE INDEX IF NOT EXISTS ix_risks_project_id ON oe_risks_risk (project_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- DWG TAKEOFF
-- ══════════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS oe_dwg_takeoff_drawing (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    file_path TEXT,
    scale NUMERIC,
    uploaded_by UUID REFERENCES oe_users_user(id),
    metadata JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_dwg_drawings_project_id ON oe_dwg_takeoff_drawing (project_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- ADDITIONAL CORE TABLES
-- ══════════════════════════════════════════════════════════════════════════════

-- Meetings
CREATE TABLE IF NOT EXISTS oe_meetings_meeting (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    title TEXT NOT NULL,
    meeting_date TIMESTAMPTZ NOT NULL,
    duration_minutes INTEGER,
    location TEXT,
    notes TEXT,
    created_by UUID REFERENCES oe_users_user(id)
);

-- Field Reports
CREATE TABLE IF NOT EXISTS oe_fieldreports_report (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    report_date DATE NOT NULL,
    content TEXT,
    weather TEXT,
    workforce_count INTEGER,
    created_by UUID REFERENCES oe_users_user(id)
);

-- Assemblies
CREATE TABLE IF NOT EXISTS oe_assemblies_assembly (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    code TEXT NOT NULL,
    name TEXT NOT NULL,
    description TEXT,
    unit TEXT NOT NULL DEFAULT 'pcs',
    quantity NUMERIC NOT NULL DEFAULT 1,
    total_price NUMERIC NOT NULL DEFAULT 0,
    metadata JSONB NOT NULL DEFAULT '{}'
);

-- Change Orders
CREATE TABLE IF NOT EXISTS oe_changeorders_changeorder (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    number TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'pending',
    impact_amount NUMERIC,
    impact_days INTEGER,
    approved_by UUID REFERENCES oe_users_user(id),
    approved_at TIMESTAMPTZ
);

-- Transmittals
CREATE TABLE IF NOT EXISTS oe_transmittals_transmittal (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    number TEXT NOT NULL,
    recipient_name TEXT NOT NULL,
    recipient_company TEXT,
    subject TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'draft'
);

-- Punch List
CREATE TABLE IF NOT EXISTS oe_punchlist_item (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    description TEXT NOT NULL,
    location TEXT,
    status TEXT NOT NULL DEFAULT 'open',
    priority TEXT NOT NULL DEFAULT 'medium',
    assigned_to UUID REFERENCES oe_users_user(id),
    due_date DATE
);

-- RFI (Request for Information)
CREATE TABLE IF NOT EXISTS oe_rfi_rfi (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    number TEXT NOT NULL,
    subject TEXT NOT NULL,
    question TEXT NOT NULL,
    answer TEXT,
    status TEXT NOT NULL DEFAULT 'open',
    priority TEXT NOT NULL DEFAULT 'normal',
    asked_by UUID REFERENCES oe_users_user(id),
    answered_by UUID REFERENCES oe_users_user(id)
);

-- NCR (Non-Conformance Report)
CREATE TABLE IF NOT EXISTS oe_ncr_ncr (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    number TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    type TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'open',
    severity TEXT NOT NULL DEFAULT 'minor',
    raised_by UUID REFERENCES oe_users_user(id),
    assigned_to UUID REFERENCES oe_users_user(id),
    resolved_at TIMESTAMPTZ
);

-- Notifications
CREATE TABLE IF NOT EXISTS oe_notifications_notification (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    user_id UUID NOT NULL REFERENCES oe_users_user(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    message TEXT,
    read BOOLEAN NOT NULL DEFAULT FALSE,
    link TEXT,
    type TEXT
);

CREATE INDEX IF NOT EXISTS ix_notifications_user_id ON oe_notifications_notification (user_id);

-- Comments (for collaboration)
CREATE TABLE IF NOT EXISTS oe_collaboration_comment (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    entity_type TEXT NOT NULL,
    entity_id UUID NOT NULL,
    content TEXT NOT NULL,
    user_id UUID NOT NULL REFERENCES oe_users_user(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS ix_comments_entity ON oe_collaboration_comment (entity_type, entity_id);

-- Dashboards
CREATE TABLE IF NOT EXISTS oe_dashboards_dashboard (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    org_id UUID NOT NULL,
    user_id UUID REFERENCES oe_users_user(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    config JSONB NOT NULL DEFAULT '{}',
    is_default BOOLEAN NOT NULL DEFAULT FALSE
);

-- Dashboards Widgets
CREATE TABLE IF NOT EXISTS oe_dashboards_widget (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    dashboard_id UUID NOT NULL REFERENCES oe_dashboards_dashboard(id) ON DELETE CASCADE,
    widget_type TEXT NOT NULL,
    title TEXT,
    config JSONB NOT NULL DEFAULT '{}',
    position INTEGER NOT NULL DEFAULT 0
);

-- Requirements
CREATE TABLE IF NOT EXISTS oe_requirements_requirement (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    number TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    category TEXT,
    status TEXT NOT NULL DEFAULT 'draft'
);

-- Validation Reports
CREATE TABLE IF NOT EXISTS oe_validation_report (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    report_type TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    results JSONB NOT NULL DEFAULT '[]',
    validated_by UUID REFERENCES oe_users_user(id)
);

-- AI Estimates
CREATE TABLE IF NOT EXISTS oe_ai_estimate (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    input_data JSONB NOT NULL DEFAULT '{}',
    output_data JSONB NOT NULL DEFAULT '{}',
    model_used TEXT,
    created_by UUID REFERENCES oe_users_user(id)
);

-- EAC Rules
CREATE TABLE IF NOT EXISTS oe_eac_rule (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    org_id UUID NOT NULL,
    name TEXT NOT NULL,
    description TEXT,
    rule_type TEXT NOT NULL,
    definition JSONB NOT NULL DEFAULT '{}',
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE INDEX IF NOT EXISTS ix_eac_rules_org_id ON oe_eac_rule (org_id);

-- EAC Rulesets
CREATE TABLE IF NOT EXISTS oe_eac_ruleset (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    org_id UUID NOT NULL,
    name TEXT NOT NULL,
    description TEXT,
    rules JSONB NOT NULL DEFAULT '[]',
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE INDEX IF NOT EXISTS ix_eac_rulesets_org_id ON oe_eac_ruleset (org_id);

-- EAC Runs
CREATE TABLE IF NOT EXISTS oe_eac_run (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ruleset_id UUID REFERENCES oe_eac_ruleset(id) ON DELETE SET NULL,
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    results JSONB NOT NULL DEFAULT '{}',
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS ix_eac_runs_project_id ON oe_eac_run (project_id);

-- Full EVM (Earned Value Management)
CREATE TABLE IF NOT EXISTS oe_full_evm_record (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    data_date DATE NOT NULL,
    planned_value NUMERIC NOT NULL DEFAULT 0,
    earned_value NUMERIC NOT NULL DEFAULT 0,
    actual_cost NUMERIC NOT NULL DEFAULT 0,
    metadata JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_full_evm_project_date ON oe_full_evm_record (project_id, data_date);

-- Inspections
CREATE TABLE IF NOT EXISTS oe_inspections_inspection (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT,
    inspection_date TIMESTAMPTZ NOT NULL,
    location TEXT,
    inspector_name TEXT,
    results TEXT,
    status TEXT NOT NULL DEFAULT 'scheduled'
);

-- Safety Incidents
CREATE TABLE IF NOT EXISTS oe_safety_incident (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    incident_date TIMESTAMPTZ NOT NULL,
    severity TEXT NOT NULL DEFAULT 'minor',
    status TEXT NOT NULL DEFAULT 'open',
    reported_by UUID REFERENCES oe_users_user(id),
    assigned_to UUID REFERENCES oe_users_user(id),
    resolution TEXT
);

-- Markups
CREATE TABLE IF NOT EXISTS oe_markups_markup (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    name TEXT NOT NULL,
    markup_type TEXT NOT NULL,
    value NUMERIC NOT NULL DEFAULT 0,
    is_percentage BOOLEAN NOT NULL DEFAULT TRUE,
    applies_to JSONB NOT NULL DEFAULT '[]'
);

-- Translations
CREATE TABLE IF NOT EXISTS oe_i18n_translation (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    locale TEXT NOT NULL,
    key TEXT NOT NULL,
    value TEXT NOT NULL,
    context TEXT
);

CREATE UNIQUE INDEX IF NOT EXISTS ix_translations_locale_key ON oe_i18n_translation (locale, key);

-- Enterprise Workflows
CREATE TABLE IF NOT EXISTS oe_workflows_workflow (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    org_id UUID NOT NULL,
    name TEXT NOT NULL,
    description TEXT,
    definition JSONB NOT NULL DEFAULT '{}',
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- Integrations
CREATE TABLE IF NOT EXISTS oe_integrations_integration (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    org_id UUID NOT NULL,
    name TEXT NOT NULL,
    integration_type TEXT NOT NULL,
    config JSONB NOT NULL DEFAULT '{}',
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- BIM Requirements
CREATE TABLE IF NOT EXISTS oe_bim_requirements_requirement (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT,
    category TEXT,
    requirement_text TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'open'
);

-- Correspondence
CREATE TABLE IF NOT EXISTS oe_correspondence_correspondence (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    subject TEXT NOT NULL,
    sender TEXT NOT NULL,
    recipient TEXT NOT NULL,
    date TIMESTAMPTZ NOT NULL,
    content TEXT,
    category TEXT
);

-- Collaboration Locks
CREATE TABLE IF NOT EXISTS oe_collaboration_locks_lock (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    entity_type TEXT NOT NULL,
    entity_id UUID NOT NULL,
    user_id UUID NOT NULL REFERENCES oe_users_user(id),
    lock_type TEXT NOT NULL DEFAULT 'edit'
);

CREATE UNIQUE INDEX IF NOT EXISTS ix_locks_entity ON oe_collaboration_locks_lock (entity_type, entity_id);

-- Tender Documents
CREATE TABLE IF NOT EXISTS oe_tendering_document (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    tender_id UUID,
    name TEXT NOT NULL,
    file_path TEXT,
    file_type TEXT,
    uploaded_by UUID REFERENCES oe_users_user(id)
);

-- Tenders
CREATE TABLE IF NOT EXISTS oe_tendering_tender (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    title TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'draft',
    submission_deadline TIMESTAMPTZ,
    estimated_value NUMERIC
);

-- Bids
CREATE TABLE IF NOT EXISTS oe_tendering_bid (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    tender_id UUID NOT NULL,
    bidder_name TEXT NOT NULL,
    bidder_contact TEXT,
    amount NUMERIC,
    valid_until TIMESTAMPTZ,
    status TEXT NOT NULL DEFAULT 'submitted',
    proposal_file TEXT
);

-- RFQs
CREATE TABLE IF NOT EXISTS oe_rfq_rfq (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    number TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'draft',
    deadline TIMESTAMPTZ,
    created_by UUID REFERENCES oe_users_user(id)
);

-- Purchase Orders
CREATE TABLE IF NOT EXISTS oe_procurement_purchaseorder (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    number TEXT NOT NULL,
    supplier_id UUID,
    order_date DATE NOT NULL,
    delivery_date DATE,
    status TEXT NOT NULL DEFAULT 'draft',
    total_amount NUMERIC,
    notes TEXT
);

-- Suppliers
CREATE TABLE IF NOT EXISTS oe_procurement_supplier (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    name TEXT NOT NULL,
    contact_name TEXT,
    email TEXT,
    phone TEXT,
    address TEXT,
    country TEXT,
    notes TEXT
);

-- Chat Messages
CREATE TABLE IF NOT EXISTS oe_erp_chat_message (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    user_id UUID REFERENCES oe_users_user(id) ON DELETE SET NULL,
    role TEXT NOT NULL,
    content TEXT NOT NULL,
    metadata JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_chat_messages_project_id ON oe_erp_chat_message (project_id);

-- Cost Models
CREATE TABLE IF NOT EXISTS oe_costmodel_costmodel (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    description TEXT,
    config JSONB NOT NULL DEFAULT '{}',
    created_by UUID REFERENCES oe_users_user(id)
);

-- Compliance Checks
CREATE TABLE IF NOT EXISTS oe_compliance_check (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    check_type TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    result JSONB,
    checked_by UUID REFERENCES oe_users_user(id),
    checked_at TIMESTAMPTZ
);

-- Submittals
CREATE TABLE IF NOT EXISTS oe_submittals_submittal (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    number TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'pending',
    due_date DATE,
    submitted_at TIMESTAMPTZ,
    submitted_by UUID REFERENCES oe_users_user(id)
);

-- Jobs / Background Tasks
CREATE TABLE IF NOT EXISTS oe_jobs_job (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    job_type TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    payload JSONB NOT NULL DEFAULT '{}',
    result JSONB,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    error TEXT
);

CREATE INDEX IF NOT EXISTS ix_jobs_status ON oe_jobs_job (status);

-- Cost Catalog Items
CREATE TABLE IF NOT EXISTS oe_catalog_item (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    code TEXT NOT NULL,
    name TEXT NOT NULL,
    description TEXT,
    unit TEXT NOT NULL DEFAULT 'pcs',
    unit_price NUMERIC NOT NULL DEFAULT 0,
    category TEXT,
    subcategory TEXT,
    specifications JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_catalog_items_code ON oe_catalog_item (code);

-- Takeoff Items
CREATE TABLE IF NOT EXISTS oe_takeoff_item (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID NOT NULL REFERENCES oe_projects_project(id) ON DELETE CASCADE,
    drawing_id UUID,
    element_id TEXT,
    quantity NUMERIC NOT NULL DEFAULT 0,
    unit TEXT NOT NULL DEFAULT 'pcs',
    description TEXT,
    boq_item_id UUID,
    created_by UUID REFERENCES oe_users_user(id)
);

CREATE INDEX IF NOT EXISTS ix_takeoff_items_project_id ON oe_takeoff_item (project_id);

-- BIM Model Diffs
CREATE TABLE IF NOT EXISTS oe_bim_hub_modeldiff (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    model_id UUID NOT NULL REFERENCES oe_bim_hub_model(id) ON DELETE CASCADE,
    previous_model_id UUID,
    diff_data JSONB NOT NULL DEFAULT '{}',
    created_by UUID REFERENCES oe_users_user(id)
);

CREATE INDEX IF NOT EXISTS ix_model_diffs_model_id ON oe_bim_hub_modeldiff (model_id);

-- CDE Documents (Common Data Environment)
CREATE TABLE IF NOT EXISTS oe_cde_document (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    version TEXT NOT NULL DEFAULT '1.0',
    status TEXT NOT NULL DEFAULT 'draft',
    file_path TEXT,
    file_type TEXT,
    classification TEXT,
    uploaded_by UUID REFERENCES oe_users_user(id),
    metadata JSONB NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS ix_cde_documents_project_id ON oe_cde_document (project_id);

-- Architecture Map
CREATE TABLE IF NOT EXISTS oe_architecture_map (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    project_id UUID REFERENCES oe_projects_project(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    data JSONB NOT NULL DEFAULT '{}',
    created_by UUID REFERENCES oe_users_user(id)
);

-- ══════════════════════════════════════════════════════════════════════════════
-- AUTO-UPDATE TRIGGER
-- ══════════════════════════════════════════════════════════════════════════════

-- Function to auto-update updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply trigger to all tables with updated_at column
DO $$
DECLARE
    t TEXT;
BEGIN
    FOR t IN SELECT table_name FROM information_schema.columns WHERE column_name = 'updated_at' AND table_schema = 'public'
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS update_%s_updated_at ON %I; CREATE TRIGGER update_%s_updated_at BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();', t, t, t, t);
    END LOOP;
END;
$$;