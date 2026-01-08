-- =============================================
-- blockchain_land_system_init.sql
-- Complete Database Initialization for Blockchain Land System
-- Indonesia Land Registry Blockchain Platform
-- =============================================

-- Create database
-- CREATE DATABASE blockchain_land_system
--     ENCODING 'UTF8'
--     LC_COLLATE 'en_US.UTF-8'
--     LC_CTYPE 'en_US.UTF-8'
--     TEMPLATE template0;

-- \c blockchain_land_system;

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE EXTENSION IF NOT EXISTS tablefunc;

-- Create schemas
CREATE SCHEMA IF NOT EXISTS core;
CREATE SCHEMA IF NOT EXISTS spatial;
CREATE SCHEMA IF NOT EXISTS transaction;
CREATE SCHEMA IF NOT EXISTS tax;
CREATE SCHEMA IF NOT EXISTS legal;
CREATE SCHEMA IF NOT EXISTS blockchain;
CREATE SCHEMA IF NOT EXISTS integration;
CREATE SCHEMA IF NOT EXISTS audit;
CREATE SCHEMA IF NOT EXISTS report;

-- Create application roles
CREATE ROLE land_admin WITH LOGIN PASSWORD 'secure_password_123';
CREATE ROLE land_app_user WITH LOGIN PASSWORD 'app_user_password_456';
CREATE ROLE land_readonly WITH LOGIN PASSWORD 'readonly_password_789';

-- Grant schema permissions
GRANT ALL PRIVILEGES ON DATABASE blockchain_land_system TO land_admin;
GRANT USAGE ON ALL SCHEMAS IN DATABASE blockchain_land_system TO land_app_user, land_readonly;

-- Set default permissions for each schema
ALTER DEFAULT PRIVILEGES IN SCHEMA core GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO land_app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA core GRANT SELECT ON TABLES TO land_readonly;

ALTER DEFAULT PRIVILEGES IN SCHEMA spatial GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO land_app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA spatial GRANT SELECT ON TABLES TO land_readonly;

ALTER DEFAULT PRIVILEGES IN SCHEMA transaction GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO land_app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA transaction GRANT SELECT ON TABLES TO land_readonly;

ALTER DEFAULT PRIVILEGES IN SCHEMA tax GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO land_app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA tax GRANT SELECT ON TABLES TO land_readonly;

ALTER DEFAULT PRIVILEGES IN SCHEMA legal GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO land_app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA legal GRANT SELECT ON TABLES TO land_readonly;

ALTER DEFAULT PRIVILEGES IN SCHEMA blockchain GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO land_app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA blockchain GRANT SELECT ON TABLES TO land_readonly;

ALTER DEFAULT PRIVILEGES IN SCHEMA integration GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO land_app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA integration GRANT SELECT ON TABLES TO land_readonly;

ALTER DEFAULT PRIVILEGES IN SCHEMA audit GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO land_app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA audit GRANT SELECT ON TABLES TO land_readonly;

ALTER DEFAULT PRIVILEGES IN SCHEMA report GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO land_app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA report GRANT SELECT ON TABLES TO land_readonly;

-- Grant sequence permissions
ALTER DEFAULT PRIVILEGES IN DATABASE blockchain_land_system GRANT USAGE ON SEQUENCES TO land_app_user;

-- =============================================
-- CORE SCHEMA - Main Data & References
-- =============================================
SET search_path TO core;

-- Master tables for administrative divisions
CREATE TABLE provinces (
    code VARCHAR(10) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    blockchain_hash VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(100) DEFAULT 'SYSTEM'
);

CREATE TABLE cities (
    code VARCHAR(10) PRIMARY KEY,
    province_code VARCHAR(10) NOT NULL,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(20) CHECK (type IN ('KABUPATEN', 'KOTA')),
    blockchain_hash VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(100) DEFAULT 'SYSTEM',
    FOREIGN KEY (province_code) REFERENCES provinces(code)
);

CREATE TABLE districts (
    code VARCHAR(10) PRIMARY KEY,
    city_code VARCHAR(10) NOT NULL,
    name VARCHAR(100) NOT NULL,
    blockchain_hash VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(100) DEFAULT 'SYSTEM',
    FOREIGN KEY (city_code) REFERENCES cities(code)
);

CREATE TABLE villages (
    code VARCHAR(10) PRIMARY KEY,
    district_code VARCHAR(10) NOT NULL,
    name VARCHAR(100) NOT NULL,
    blockchain_hash VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(100) DEFAULT 'SYSTEM',
    FOREIGN KEY (district_code) REFERENCES districts(code)
);

-- Land classification master data
CREATE TABLE land_types (
    code VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(100) DEFAULT 'SYSTEM'
);

CREATE TABLE land_right_types (
    code VARCHAR(20) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    duration_years INTEGER,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(100) DEFAULT 'SYSTEM'
);

-- Users and authentication
CREATE TABLE users (
    id BIGSERIAL PRIMARY KEY,
    user_type VARCHAR(20) NOT NULL CHECK (user_type IN ('INDIVIDUAL', 'NOTARY', 'BPN_OFFICER', 'BANK_OFFICER', 'SURVEYOR', 'GOVERNMENT')),
    username VARCHAR(100) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone_number VARCHAR(20),

    -- Individual data
    nik VARCHAR(16) UNIQUE,
    full_name VARCHAR(255) NOT NULL,
    date_of_birth DATE,
    place_of_birth VARCHAR(100),
    gender VARCHAR(10) CHECK (gender IN ('MALE', 'FEMALE')),
    address TEXT,

    -- Professional data
    professional_license_number VARCHAR(100),
    institution_name VARCHAR(255),
    institution_address TEXT,

    -- Blockchain identity
    blockchain_address VARCHAR(42) UNIQUE,
    public_key TEXT,

    -- Authentication
    password_hash VARCHAR(255) NOT NULL,
    salt VARCHAR(255) NOT NULL,
    mfa_secret VARCHAR(100),

    -- Status
    verification_status VARCHAR(20) DEFAULT 'PENDING' CHECK (verification_status IN ('PENDING', 'VERIFIED', 'REJECTED')),
    is_active BOOLEAN DEFAULT TRUE,
    is_blocked BOOLEAN DEFAULT FALSE,

    -- Audit
    last_login_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_nik_length CHECK (LENGTH(nik) = 16 OR nik IS NULL)
);

CREATE TABLE user_roles (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    role_code VARCHAR(50) NOT NULL,
    assigned_by BIGINT NOT NULL,
    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    expires_at TIMESTAMP,

    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (assigned_by) REFERENCES users(id)
);

-- Main land parcels table
CREATE TABLE land_parcels (
    id BIGSERIAL PRIMARY KEY,
    land_id VARCHAR(50) UNIQUE NOT NULL,
    certificate_number VARCHAR(100) UNIQUE NOT NULL,
    nop VARCHAR(50),
    previous_certificate_number VARCHAR(100),

    -- Ownership information
    owner_name VARCHAR(255) NOT NULL,
    owner_nik VARCHAR(16),
    owner_address TEXT,
    owner_phone VARCHAR(20),
    owner_email VARCHAR(255),

    -- Spatial data (references to spatial schema)
    geohash VARCHAR(12),
    area_sqm DECIMAL(12, 2) NOT NULL,
    measured_area_sqm DECIMAL(12, 2),

    -- Land classification
    land_type VARCHAR(50) NOT NULL,
    land_right_type VARCHAR(20) NOT NULL,
    land_use_type VARCHAR(100),

    -- Address
    province_code VARCHAR(10) NOT NULL,
    city_code VARCHAR(10) NOT NULL,
    district_code VARCHAR(10) NOT NULL,
    village_code VARCHAR(10) NOT NULL,
    address_text TEXT,
    rt VARCHAR(5),
    rw VARCHAR(5),
    zip_code VARCHAR(10),

    -- Status and verification
    verification_status VARCHAR(20) DEFAULT 'PENDING' CHECK (verification_status IN ('PENDING', 'VERIFIED', 'REJECTED')),
    verification_notes TEXT,
    verified_by BIGINT,
    verified_at TIMESTAMP,

    -- Blockchain data
    token_id VARCHAR(100),
    owner_blockchain_address VARCHAR(42),
    blockchain_transaction_hash VARCHAR(66),
    block_number BIGINT,

    -- Audit trail
    created_by BIGINT NOT NULL,
    updated_by BIGINT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    -- Foreign keys
    FOREIGN KEY (province_code) REFERENCES provinces(code),
    FOREIGN KEY (city_code) REFERENCES cities(code),
    FOREIGN KEY (district_code) REFERENCES districts(code),
    FOREIGN KEY (village_code) REFERENCES villages(code),
    FOREIGN KEY (land_type) REFERENCES land_types(code),
    FOREIGN KEY (land_right_type) REFERENCES land_right_types(code),
    FOREIGN KEY (verified_by) REFERENCES users(id),
    FOREIGN KEY (created_by) REFERENCES users(id)
);

CREATE TABLE land_ownership_history (
    id BIGSERIAL PRIMARY KEY,
    land_id VARCHAR(50) NOT NULL,
    sequence_number INTEGER NOT NULL,

    -- Owner data
    owner_name VARCHAR(255) NOT NULL,
    owner_nik VARCHAR(16),
    owner_address TEXT,

    -- Ownership period
    ownership_start_date DATE NOT NULL,
    ownership_end_date DATE,

    -- Transfer details
    transfer_type VARCHAR(20) NOT NULL CHECK (transfer_type IN ('JUAL_BELI', 'WARIS', 'HIBAH', 'LELANG', 'PECAH_SERTIFIKAT')),
    transfer_reason TEXT,

    -- Transaction data
    transaction_value DECIMAL(20, 2),
    transaction_currency VARCHAR(3) DEFAULT 'IDR',

    -- Supporting documents
    supporting_document_url TEXT,
    notary_name VARCHAR(255),
    notary_registration_number VARCHAR(100),

    -- Blockchain
    blockchain_transaction_hash VARCHAR(66),
    block_number BIGINT,

    -- Audit
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,

    FOREIGN KEY (land_id) REFERENCES land_parcels(land_id),
    FOREIGN KEY (created_by) REFERENCES users(id),
    UNIQUE(land_id, sequence_number)
);

-- System configuration
CREATE TABLE system_config (
    id BIGSERIAL PRIMARY KEY,
    config_key VARCHAR(100) UNIQUE NOT NULL,
    config_value TEXT NOT NULL,
    config_type VARCHAR(20) DEFAULT 'STRING' CHECK (config_type IN ('STRING', 'NUMBER', 'BOOLEAN', 'JSON')),
    description TEXT,
    is_encrypted BOOLEAN DEFAULT FALSE,
    updated_by BIGINT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (updated_by) REFERENCES users(id)
);

-- Notification templates
CREATE TABLE notification_templates (
    id BIGSERIAL PRIMARY KEY,
    template_code VARCHAR(100) UNIQUE NOT NULL,
    template_name VARCHAR(255) NOT NULL,
    subject VARCHAR(255),
    body_template TEXT NOT NULL,
    variables JSONB,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(100) DEFAULT 'SYSTEM'
);

-- =============================================
-- SPATIAL SCHEMA - Geographic Data
-- =============================================
SET search_path TO spatial;

CREATE TABLE land_surveys (
    id BIGSERIAL PRIMARY KEY,
    survey_id VARCHAR(100) UNIQUE NOT NULL,
    land_id VARCHAR(50) NOT NULL,

    -- Surveyor information
    surveyor_user_id BIGINT NOT NULL,
    surveyor_name VARCHAR(255),
    surveyor_license_number VARCHAR(100),

    -- Survey data
    survey_method VARCHAR(50) CHECK (survey_method IN ('GPS', 'TOTAL_STATION', 'DRONE', 'SATELLITE')),
    survey_date DATE NOT NULL,
    survey_accuracy DECIMAL(5, 2),

    -- Boundary data
    boundary_points JSONB NOT NULL,
    boundary_polygon GEOMETRY(POLYGON, 4326),
    measured_area_sqm DECIMAL(12, 2),

    -- Documents
    survey_report_url TEXT,
    sketch_image_url TEXT,
    gps_track_file_url TEXT,

    -- Status
    survey_status VARCHAR(20) DEFAULT 'DRAFT' CHECK (survey_status IN ('DRAFT', 'COMPLETED', 'VERIFIED', 'REJECTED')),
    verified_by BIGINT,
    verified_at TIMESTAMP,

    -- Blockchain
    survey_hash VARCHAR(255),
    blockchain_transaction_hash VARCHAR(66),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id),
    FOREIGN KEY (surveyor_user_id) REFERENCES core.users(id),
    FOREIGN KEY (verified_by) REFERENCES core.users(id)
);

CREATE TABLE spatial_references (
    id BIGSERIAL PRIMARY KEY,
    land_id VARCHAR(50) NOT NULL,

    -- Geographic references
    elevation DECIMAL(8, 2),
    slope_percentage DECIMAL(5, 2),
    soil_type VARCHAR(100),
    flood_risk_level VARCHAR(20) CHECK (flood_risk_level IN ('RENDAH', 'SEDANG', 'TINGGI')),
    earthquake_zone VARCHAR(50),

    -- Boundaries and distances
    adjacent_lands VARCHAR(50)[],
    distance_to_road DECIMAL(8, 2),
    distance_to_river DECIMAL(8, 2),

    -- Zoning information
    zoning_type VARCHAR(100),
    building_coverage_ratio DECIMAL(5, 4),
    floor_area_ratio DECIMAL(5, 4),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id)
);

CREATE TABLE survey_points (
    id BIGSERIAL PRIMARY KEY,
    survey_id BIGINT NOT NULL,
    point_number INTEGER NOT NULL,
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    elevation DECIMAL(8, 2),
    accuracy DECIMAL(5, 2),
    point_type VARCHAR(20) CHECK (point_type IN ('BOUNDARY', 'REFERENCE', 'CONTROL')),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (survey_id) REFERENCES land_surveys(id),
    UNIQUE(survey_id, point_number)
);

CREATE TABLE spatial_indexes (
    id BIGSERIAL PRIMARY KEY,
    geohash VARCHAR(12) NOT NULL,
    land_ids VARCHAR(50)[] NOT NULL,
    center_point GEOMETRY(POINT, 4326),
    bounding_box GEOMETRY(POLYGON, 4326),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(geohash)
);

CREATE TABLE elevation_data (
    id BIGSERIAL PRIMARY KEY,
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    elevation DECIMAL(8, 2) NOT NULL,
    source VARCHAR(50) CHECK (source IN ('BIG', 'SRTM', 'LIDAR', 'SURVEY')),
    accuracy DECIMAL(5, 2),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =============================================
-- TRANSACTION SCHEMA - Business Transactions
-- =============================================
SET search_path TO transaction;

CREATE TABLE land_transactions (
    id BIGSERIAL PRIMARY KEY,
    transaction_id VARCHAR(100) UNIQUE NOT NULL,
    land_id VARCHAR(50) NOT NULL,

    -- Parties involved
    seller_user_id BIGINT NOT NULL,
    seller_blockchain_address VARCHAR(42),
    buyer_user_id BIGINT,
    buyer_blockchain_address VARCHAR(42),
    notary_user_id BIGINT,

    -- Transaction details
    transaction_type VARCHAR(20) NOT NULL CHECK (transaction_type IN ('JUAL_BELI', 'HIBAH', 'WARIS', 'BALIK_NAMA', 'PECAH_SERTIFIKAT')),
    transaction_status VARCHAR(20) DEFAULT 'DRAFT' CHECK (transaction_status IN ('DRAFT', 'PENDING', 'APPROVED', 'REJECTED', 'COMPLETED', 'CANCELLED')),
    transaction_value DECIMAL(20, 2),
    transaction_currency VARCHAR(3) DEFAULT 'IDR',

    -- Smart contract data
    smart_contract_address VARCHAR(42),
    escrow_blockchain_address VARCHAR(42),
    escrow_amount DECIMAL(20, 2),

    -- Documents
    agreement_document_url TEXT,
    payment_proof_url TEXT,

    -- Timeline
    offered_at TIMESTAMP,
    accepted_at TIMESTAMP,
    payment_received_at TIMESTAMP,
    completed_at TIMESTAMP,
    cancelled_at TIMESTAMP,
    cancellation_reason TEXT,

    -- Blockchain execution
    blockchain_transaction_hash VARCHAR(66),
    block_number BIGINT,
    gas_used BIGINT,
    gas_price BIGINT,

    -- Audit trail
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id),
    FOREIGN KEY (seller_user_id) REFERENCES core.users(id),
    FOREIGN KEY (buyer_user_id) REFERENCES core.users(id),
    FOREIGN KEY (notary_user_id) REFERENCES core.users(id),
    FOREIGN KEY (created_by) REFERENCES core.users(id)
);

CREATE TABLE land_mortgages (
    id BIGSERIAL PRIMARY KEY,
    mortgage_id VARCHAR(100) UNIQUE NOT NULL,
    land_id VARCHAR(50) NOT NULL,

    -- Parties involved
    debtor_user_id BIGINT NOT NULL,
    creditor_user_id BIGINT NOT NULL,
    notary_user_id BIGINT,

    -- Mortgage details
    mortgage_type VARCHAR(50) NOT NULL CHECK (mortgage_type IN ('KPR', 'KREDIT_BIASA', 'GADAI')),
    loan_amount DECIMAL(20, 2) NOT NULL,
    loan_currency VARCHAR(3) DEFAULT 'IDR',
    interest_rate DECIMAL(5, 2),
    loan_period_months INTEGER,

    -- Status
    mortgage_status VARCHAR(20) DEFAULT 'ACTIVE' CHECK (mortgage_status IN ('ACTIVE', 'SETTLED', 'DEFAULTED', 'CANCELLED')),
    registered_date DATE NOT NULL,
    settled_date DATE,

    -- Documents
    mortgage_deed_url TEXT,
    mortgage_certificate_url TEXT,

    -- Blockchain
    mortgage_token_id VARCHAR(100),
    blockchain_transaction_hash VARCHAR(66),
    block_number BIGINT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id),
    FOREIGN KEY (debtor_user_id) REFERENCES core.users(id),
    FOREIGN KEY (creditor_user_id) REFERENCES core.users(id),
    FOREIGN KEY (notary_user_id) REFERENCES core.users(id)
);

CREATE TABLE mortgage_payments (
    id BIGSERIAL PRIMARY KEY,
    mortgage_id BIGINT NOT NULL,
    installment_number INTEGER NOT NULL,
    due_date DATE NOT NULL,
    amount_due DECIMAL(15, 2) NOT NULL,
    amount_paid DECIMAL(15, 2) DEFAULT 0,
    paid_date DATE,
    payment_status VARCHAR(20) DEFAULT 'PENDING' CHECK (payment_status IN ('PENDING', 'PAID', 'OVERDUE', 'PARTIAL')),

    -- Blockchain
    payment_transaction_hash VARCHAR(66),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (mortgage_id) REFERENCES land_mortgages(id),
    UNIQUE(mortgage_id, installment_number)
);

-- Workflow management
CREATE TABLE approval_workflows (
    id BIGSERIAL PRIMARY KEY,
    workflow_type VARCHAR(50) NOT NULL CHECK (workflow_type IN ('LAND_REGISTRATION', 'OWNERSHIP_TRANSFER', 'MORTGAGE_REGISTRATION', 'DOCUMENT_VERIFICATION')),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    steps JSONB NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,

    FOREIGN KEY (created_by) REFERENCES core.users(id)
);

CREATE TABLE approval_requests (
    id BIGSERIAL PRIMARY KEY,
    workflow_id BIGINT NOT NULL,
    entity_type VARCHAR(50) NOT NULL,
    entity_id VARCHAR(100) NOT NULL,
    current_step INTEGER DEFAULT 1,
    status VARCHAR(20) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED', 'CANCELLED')),
    requested_by BIGINT NOT NULL,
    requested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,

    FOREIGN KEY (workflow_id) REFERENCES approval_workflows(id),
    FOREIGN KEY (requested_by) REFERENCES core.users(id)
);

CREATE TABLE approval_steps (
    id BIGSERIAL PRIMARY KEY,
    approval_request_id BIGINT NOT NULL,
    step_number INTEGER NOT NULL,
    approver_role VARCHAR(50) NOT NULL,
    approver_user_id BIGINT,
    status VARCHAR(20) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
    comments TEXT,
    approved_at TIMESTAMP,

    FOREIGN KEY (approval_request_id) REFERENCES approval_requests(id),
    FOREIGN KEY (approver_user_id) REFERENCES core.users(id)
);

CREATE TABLE transaction_escrow (
    id BIGSERIAL PRIMARY KEY,
    transaction_id BIGINT NOT NULL,
    escrow_address VARCHAR(42) NOT NULL,
    amount DECIMAL(20, 2) NOT NULL,
    currency VARCHAR(3) DEFAULT 'IDR',
    released_amount DECIMAL(20, 2) DEFAULT 0,
    status VARCHAR(20) DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'RELEASED', 'REFUNDED', 'CANCELLED')),

    -- Blockchain
    escrow_transaction_hash VARCHAR(66),
    release_transaction_hash VARCHAR(66),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (transaction_id) REFERENCES land_transactions(id)
);

CREATE TABLE payment_schedules (
    id BIGSERIAL PRIMARY KEY,
    transaction_id BIGINT NOT NULL,
    schedule_type VARCHAR(50) NOT NULL CHECK (schedule_type IN ('DOWN_PAYMENT', 'INSTALLMENT', 'FINAL_PAYMENT')),
    due_date DATE NOT NULL,
    amount DECIMAL(15, 2) NOT NULL,
    status VARCHAR(20) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'PAID', 'OVERDUE')),
    paid_date DATE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (transaction_id) REFERENCES land_transactions(id)
);

-- =============================================
-- TAX SCHEMA - Taxation System
-- =============================================
SET search_path TO tax;

CREATE TABLE land_taxes (
    id BIGSERIAL PRIMARY KEY,
    land_id VARCHAR(50) NOT NULL,

    -- Tax identification
    tax_type VARCHAR(50) NOT NULL CHECK (tax_type IN ('PBB', 'BPHTB', 'PPH_FINAL', 'DENDA_PBB', 'PENGALIHAN')),
    tax_year INTEGER,
    tax_period VARCHAR(10),

    -- Tax object data
    nop VARCHAR(30) UNIQUE NOT NULL,
    njop DECIMAL(20, 2),
    njoptkp DECIMAL(20, 2),
    tax_base DECIMAL(20, 2),

    -- Rates and calculation
    tax_rate DECIMAL(5, 4),
    calculated_tax DECIMAL(15, 2) NOT NULL,
    penalties DECIMAL(15, 2) DEFAULT 0,
    total_amount_due DECIMAL(15, 2) NOT NULL,

    -- Status and timeline
    payment_status VARCHAR(20) DEFAULT 'UNPAID' CHECK (payment_status IN ('UNPAID', 'PARTIAL', 'PAID', 'OVERDUE', 'CANCELLED')),
    issue_date DATE NOT NULL,
    due_date DATE NOT NULL,
    paid_date DATE,

    -- Payment data
    payment_method VARCHAR(50) CHECK (payment_method IN ('BANK_TRANSFER', 'E_WALLET', 'TELLER', 'QRIS', 'CREDIT_CARD')),
    payment_channel VARCHAR(100),
    payment_reference VARCHAR(100),
    receipt_number VARCHAR(100),

    -- External system integration
    external_tax_id VARCHAR(100),
    external_system VARCHAR(50) CHECK (external_system IN ('DIPENDA', 'SIMPBB', 'OTHER')),
    last_sync_at TIMESTAMP,

    -- Blockchain
    tax_hash VARCHAR(255),
    payment_transaction_hash VARCHAR(66),
    block_number BIGINT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id)
);

CREATE TABLE tax_payment_details (
    id BIGSERIAL PRIMARY KEY,
    land_tax_id BIGINT NOT NULL,
    payment_component VARCHAR(50) NOT NULL CHECK (payment_component IN ('POKOK', 'DENDA', 'BUNGA', 'ADMIN')),
    amount DECIMAL(15, 2) NOT NULL,
    component_rate DECIMAL(5, 4),
    penalty_period VARCHAR(20),
    penalty_days INTEGER,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_tax_id) REFERENCES land_taxes(id)
);

CREATE TABLE tax_calculation_rules (
    id BIGSERIAL PRIMARY KEY,
    rule_type VARCHAR(50) NOT NULL CHECK (rule_type IN ('PBB', 'BPHTB', 'PPH')),
    province_code VARCHAR(10),
    city_code VARCHAR(10),

    -- NJOPTKP
    njoptkp_amount DECIMAL(20, 2) NOT NULL,
    njoptkp_effective_date DATE NOT NULL,

    -- Tax rates
    pbb_rate DECIMAL(5, 4) DEFAULT 0.005,
    bphtb_rate DECIMAL(5, 4) DEFAULT 0.050,
    bphtb_npoptkp DECIMAL(20, 2),
    pph_rate DECIMAL(5, 4) DEFAULT 0.025,

    -- Penalties
    penalty_rate_monthly DECIMAL(5, 4) DEFAULT 0.020,
    max_penalty_months INTEGER DEFAULT 24,

    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    effective_date DATE NOT NULL,
    expiration_date DATE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,

    FOREIGN KEY (province_code) REFERENCES core.provinces(code),
    FOREIGN KEY (city_code) REFERENCES core.cities(code),
    FOREIGN KEY (created_by) REFERENCES core.users(id)
);

CREATE TABLE tax_payments (
    id BIGSERIAL PRIMARY KEY,
    land_tax_id BIGINT NOT NULL,
    payment_amount DECIMAL(15, 2) NOT NULL,
    payment_date DATE NOT NULL,
    payment_method VARCHAR(50) NOT NULL,
    payment_reference VARCHAR(100),
    receipt_url TEXT,

    -- Blockchain
    transaction_hash VARCHAR(66),
    block_number BIGINT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_tax_id) REFERENCES land_taxes(id)
);

CREATE TABLE tax_sync_logs (
    id BIGSERIAL PRIMARY KEY,
    external_system VARCHAR(50) NOT NULL,
    sync_type VARCHAR(50) NOT NULL CHECK (sync_type IN ('PULL_TAX_DATA', 'PUSH_PAYMENT', 'SYNC_MASTER_DATA')),
    sync_direction VARCHAR(10) NOT NULL CHECK (sync_direction IN ('INBOUND', 'OUTBOUND')),

    -- Sync data
    records_count INTEGER,
    successful_records INTEGER,
    failed_records INTEGER,

    -- Payload
    request_payload JSONB,
    response_payload JSONB,
    error_message TEXT,

    -- Status
    sync_status VARCHAR(20) DEFAULT 'SUCCESS' CHECK (sync_status IN ('SUCCESS', 'PARTIAL', 'FAILED')),
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,

    created_by BIGINT NOT NULL,

    FOREIGN KEY (created_by) REFERENCES core.users(id)
);

CREATE TABLE tax_exemptions (
    id BIGSERIAL PRIMARY KEY,
    land_id VARCHAR(50) NOT NULL,
    exemption_type VARCHAR(50) NOT NULL CHECK (exemption_type IN ('FULL', 'PARTIAL', 'TEMPORARY')),
    tax_type VARCHAR(50) NOT NULL,
    exemption_reason TEXT,
    exempted_amount DECIMAL(15, 2),
    start_date DATE NOT NULL,
    end_date DATE,

    -- Approval
    approved_by BIGINT,
    approved_at TIMESTAMP,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id),
    FOREIGN KEY (approved_by) REFERENCES core.users(id)
);

CREATE TABLE tax_payment_methods (
    id BIGSERIAL PRIMARY KEY,
    method_code VARCHAR(50) UNIQUE NOT NULL,
    method_name VARCHAR(100) NOT NULL,
    provider_name VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
    config JSONB,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =============================================
-- LEGAL SCHEMA - Legal Documents & Disputes
-- =============================================
SET search_path TO legal;

CREATE TABLE land_documents (
    id BIGSERIAL PRIMARY KEY,
    document_id VARCHAR(100) UNIQUE NOT NULL,
    land_id VARCHAR(50) NOT NULL,

    -- Document metadata
    document_type VARCHAR(50) NOT NULL CHECK (document_type IN ('SERTIFIKAT', 'SURAT_UKUR', 'AJB', 'WARIS', 'HIBAH', 'PPAT', 'LAINNYA')),
    document_name VARCHAR(255) NOT NULL,
    document_number VARCHAR(100),
    document_date DATE,

    -- File storage
    file_url TEXT NOT NULL,
    file_hash VARCHAR(255) NOT NULL,
    file_size BIGINT,
    mime_type VARCHAR(100),

    -- Status
    verification_status VARCHAR(20) DEFAULT 'PENDING' CHECK (verification_status IN ('PENDING', 'VERIFIED', 'REJECTED')),
    verified_by BIGINT,
    verified_at TIMESTAMP,
    rejection_reason TEXT,

    -- Blockchain
    document_hash VARCHAR(255) NOT NULL,
    blockchain_transaction_hash VARCHAR(66),
    block_number BIGINT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id),
    FOREIGN KEY (created_by) REFERENCES core.users(id),
    FOREIGN KEY (verified_by) REFERENCES core.users(id)
);

CREATE TABLE land_disputes (
    id BIGSERIAL PRIMARY KEY,
    case_number VARCHAR(100) UNIQUE NOT NULL,
    land_id VARCHAR(50) NOT NULL,

    -- Parties involved
    plaintiff_user_id BIGINT NOT NULL,
    defendant_user_id BIGINT NOT NULL,
    claimant_description TEXT,

    -- Dispute details
    dispute_type VARCHAR(50) NOT NULL CHECK (dispute_type IN ('BATAS', 'KEPEMILIKAN', 'WARISAN', 'GADAI', 'SENGKETA_KELUARGA')),
    dispute_description TEXT NOT NULL,
    case_status VARCHAR(20) DEFAULT 'OPEN' CHECK (case_status IN ('OPEN', 'IN_COURT', 'SETTLED', 'CLOSED', 'DISMISSED')),

    -- Legal process
    court_case_number VARCHAR(100),
    court_name VARCHAR(255),
    legal_document_url TEXT,

    -- Resolution
    settlement_type VARCHAR(50) CHECK (settlement_type IN ('MEDIATION', 'COURT_RULING', 'MUTUAL_AGREEMENT')),
    settlement_description TEXT,
    settlement_date DATE,

    -- Blockchain evidence
    evidence_hashes TEXT[],
    blockchain_transaction_hash VARCHAR(66),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id),
    FOREIGN KEY (plaintiff_user_id) REFERENCES core.users(id),
    FOREIGN KEY (defendant_user_id) REFERENCES core.users(id),
    FOREIGN KEY (created_by) REFERENCES core.users(id)
);

CREATE TABLE land_valuations (
    id BIGSERIAL PRIMARY KEY,
    valuation_id VARCHAR(100) UNIQUE NOT NULL,
    land_id VARCHAR(50) NOT NULL,

    -- Appraiser information
    appraiser_user_id BIGINT NOT NULL,
    appraiser_company VARCHAR(255),
    appraiser_license VARCHAR(100),

    -- Valuation results
    market_value DECIMAL(20, 2) NOT NULL,
    tax_value DECIMAL(20, 2),
    valuation_method VARCHAR(50) CHECK (valuation_method IN ('MARKET', 'INCOME', 'COST')),
    valuation_date DATE NOT NULL,
    effective_date DATE,

    -- Valuation factors
    land_condition VARCHAR(50) CHECK (land_condition IN ('BAIK', 'SEDANG', 'RUSAK')),
    location_score INTEGER CHECK (location_score >= 0 AND location_score <= 100),
    accessibility_score INTEGER,
    infrastructure_score INTEGER,

    -- Documents
    valuation_report_url TEXT,
    supporting_documents TEXT[],

    -- Blockchain
    valuation_hash VARCHAR(255),
    blockchain_transaction_hash VARCHAR(66),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id),
    FOREIGN KEY (appraiser_user_id) REFERENCES core.users(id)
);

CREATE TABLE legal_cases (
    id BIGSERIAL PRIMARY KEY,
    case_id VARCHAR(100) UNIQUE NOT NULL,
    land_id VARCHAR(50) NOT NULL,
    dispute_id BIGINT,

    -- Case details
    case_type VARCHAR(50) NOT NULL,
    case_description TEXT,
    filing_date DATE NOT NULL,
    court_name VARCHAR(255),
    judge_name VARCHAR(255),

    -- Status
    case_status VARCHAR(50) DEFAULT 'OPEN',
    next_hearing_date DATE,
    final_judgment_date DATE,

    -- Documents
    case_documents TEXT[],
    judgment_document_url TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id),
    FOREIGN KEY (dispute_id) REFERENCES land_disputes(id)
);

CREATE TABLE court_decisions (
    id BIGSERIAL PRIMARY KEY,
    legal_case_id BIGINT NOT NULL,
    decision_type VARCHAR(50) NOT NULL,
    decision_date DATE NOT NULL,
    decision_summary TEXT,
    decision_document_url TEXT,

    -- Enforcement
    is_appealed BOOLEAN DEFAULT FALSE,
    appeal_deadline DATE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (legal_case_id) REFERENCES legal_cases(id)
);

CREATE TABLE dispute_evidences (
    id BIGSERIAL PRIMARY KEY,
    dispute_id BIGINT NOT NULL,
    evidence_type VARCHAR(50) NOT NULL,
    evidence_description TEXT,
    file_url TEXT,
    file_hash VARCHAR(255),

    -- Submission
    submitted_by BIGINT NOT NULL,
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    -- Verification
    is_verified BOOLEAN DEFAULT FALSE,
    verified_by BIGINT,
    verified_at TIMESTAMP,

    FOREIGN KEY (dispute_id) REFERENCES land_disputes(id),
    FOREIGN KEY (submitted_by) REFERENCES core.users(id),
    FOREIGN KEY (verified_by) REFERENCES core.users(id)
);

-- =============================================
-- BLOCKCHAIN SCHEMA - Blockchain Data
-- =============================================
SET search_path TO blockchain;

CREATE TABLE blockchain_transactions (
    id BIGSERIAL PRIMARY KEY,
    transaction_hash VARCHAR(66) UNIQUE NOT NULL,
    block_number BIGINT NOT NULL,
    block_hash VARCHAR(66) NOT NULL,

    -- Transaction details
    from_address VARCHAR(42) NOT NULL,
    to_address VARCHAR(42),
    contract_address VARCHAR(42),

    -- Transaction data
    transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN ('LAND_REGISTER', 'OWNERSHIP_TRANSFER', 'TAX_PAYMENT', 'DISPUTE_REGISTRATION', 'SURVEY_VERIFICATION', 'DOCUMENT_UPLOAD')),
    function_name VARCHAR(100),
    function_arguments JSONB,

    -- Gas and fees
    gas_used BIGINT,
    gas_price BIGINT,
    transaction_fee DECIMAL(20, 10),

    -- Status
    transaction_status VARCHAR(20) DEFAULT 'PENDING' CHECK (transaction_status IN ('PENDING', 'SUCCESS', 'FAILED')),
    failure_reason TEXT,

    -- Related entity
    related_entity_type VARCHAR(50),
    related_entity_id VARCHAR(100),

    mined_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE smart_contract_logs (
    id BIGSERIAL PRIMARY KEY,
    transaction_hash VARCHAR(66) NOT NULL,
    contract_address VARCHAR(42) NOT NULL,
    event_name VARCHAR(100) NOT NULL,
    event_data JSONB NOT NULL,
    log_index INTEGER NOT NULL,
    block_number BIGINT NOT NULL,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (transaction_hash) REFERENCES blockchain_transactions(transaction_hash)
);

CREATE TABLE token_ownership (
    id BIGSERIAL PRIMARY KEY,
    token_id VARCHAR(100) UNIQUE NOT NULL,
    land_id VARCHAR(50) NOT NULL,
    owner_address VARCHAR(42) NOT NULL,
    token_standard VARCHAR(20) DEFAULT 'ERC721',

    -- Metadata
    token_uri TEXT,
    metadata JSONB,

    -- History
    created_block_number BIGINT NOT NULL,
    last_transfer_block_number BIGINT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (land_id) REFERENCES core.land_parcels(land_id)
);

CREATE TABLE network_nodes (
    id BIGSERIAL PRIMARY KEY,
    node_id VARCHAR(100) UNIQUE NOT NULL,
    node_type VARCHAR(20) NOT NULL CHECK (node_type IN ('VALIDATOR', 'OBSERVER', 'FULL_NODE')),
    organization VARCHAR(255) NOT NULL,
    endpoint_url VARCHAR(255),
    public_key TEXT,

    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    last_health_check TIMESTAMP,
    sync_status VARCHAR(20) DEFAULT 'SYNCING',

    -- Location
    geographic_region VARCHAR(100),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE gas_price_history (
    id BIGSERIAL PRIMARY KEY,
    network VARCHAR(50) NOT NULL,
    gas_price_gwei DECIMAL(10, 2) NOT NULL,
    base_fee_gwei DECIMAL(10, 2),
    priority_fee_gwei DECIMAL(10, 2),
    block_number BIGINT NOT NULL,

    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =============================================
-- INTEGRATION SCHEMA - External Integrations
-- =============================================
SET search_path TO integration;

CREATE TABLE api_integrations (
    id BIGSERIAL PRIMARY KEY,
    integration_name VARCHAR(255) NOT NULL,
    client_id VARCHAR(100) UNIQUE NOT NULL,
    client_secret_hash VARCHAR(255) NOT NULL,
    organization_name VARCHAR(255),

    -- Access rights
    allowed_ips CIDR[],
    allowed_domains TEXT[],
    scopes JSONB NOT NULL,
    rate_limit_per_minute INTEGER DEFAULT 60,

    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    expires_at TIMESTAMP,

    -- Audit
    last_used_at TIMESTAMP,
    total_requests BIGINT DEFAULT 0,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,

    FOREIGN KEY (created_by) REFERENCES core.users(id)
);

CREATE TABLE api_request_logs (
    id BIGSERIAL PRIMARY KEY,
    client_id VARCHAR(100) NOT NULL,
    endpoint VARCHAR(255) NOT NULL,
    method VARCHAR(10) NOT NULL,
    status_code INTEGER,
    request_headers JSONB,
    response_headers JSONB,
    ip_address INET,
    user_agent TEXT,
    processing_time_ms INTEGER,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE external_system_sync (
    id BIGSERIAL PRIMARY KEY,
    system_name VARCHAR(100) NOT NULL,
    sync_type VARCHAR(50) NOT NULL,
    last_sync_date TIMESTAMP,
    records_processed INTEGER,
    sync_status VARCHAR(20) DEFAULT 'SUCCESS',
    error_message TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE data_sync_status (
    id BIGSERIAL PRIMARY KEY,
    entity_type VARCHAR(50) NOT NULL,
    entity_id VARCHAR(100) NOT NULL,
    last_block_number BIGINT NOT NULL,
    last_sync_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    sync_status VARCHAR(20) DEFAULT 'SYNCED' CHECK (sync_status IN ('SYNCED', 'PENDING', 'ERROR')),
    error_message TEXT,

    UNIQUE(entity_type, entity_id)
);

-- =============================================
-- AUDIT SCHEMA - Audit & Monitoring
-- =============================================
SET search_path TO audit;

CREATE TABLE audit_logs (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT,
    user_type VARCHAR(20),

    -- Activity
    action_type VARCHAR(50) NOT NULL CHECK (action_type IN ('CREATE', 'UPDATE', 'DELETE', 'VIEW', 'APPROVE', 'REJECT', 'LOGIN', 'LOGOUT')),
    entity_type VARCHAR(50) NOT NULL,
    entity_id VARCHAR(100) NOT NULL,

    -- Data changes
    old_values JSONB,
    new_values JSONB,
    changed_fields TEXT[],

    -- Metadata
    ip_address INET,
    user_agent TEXT,
    request_url TEXT,

    -- Blockchain
    transaction_hash VARCHAR(66),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id) REFERENCES core.users(id)
);

CREATE TABLE notifications (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    notification_type VARCHAR(50) NOT NULL CHECK (notification_type IN ('TRANSACTION_UPDATE', 'VERIFICATION', 'PAYMENT', 'SYSTEM_ALERT', 'SECURITY')),
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,

    -- Actionable notifications
    action_url TEXT,
    action_label VARCHAR(100),

    -- Status
    is_read BOOLEAN DEFAULT FALSE,
    is_sent BOOLEAN DEFAULT FALSE,
    sent_via VARCHAR(20) DEFAULT 'IN_APP' CHECK (sent_via IN ('IN_APP', 'EMAIL', 'SMS', 'PUSH')),

    -- Metadata
    related_entity_type VARCHAR(50),
    related_entity_id VARCHAR(100),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    read_at TIMESTAMP,

    FOREIGN KEY (user_id) REFERENCES core.users(id)
);

CREATE TABLE data_checksums (
    id BIGSERIAL PRIMARY KEY,
    table_name VARCHAR(100) NOT NULL,
    record_count BIGINT NOT NULL,
    data_checksum VARCHAR(255) NOT NULL,
    blockchain_checksum VARCHAR(255),
    calculated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(table_name, calculated_at)
);

CREATE TABLE performance_metrics (
    id BIGSERIAL PRIMARY KEY,
    metric_name VARCHAR(100) NOT NULL,
    metric_value DECIMAL(15, 4) NOT NULL,
    metric_unit VARCHAR(50),
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    -- Context
    server_id VARCHAR(100),
    application_version VARCHAR(50)
);

CREATE TABLE security_events (
    id BIGSERIAL PRIMARY KEY,
    event_type VARCHAR(50) NOT NULL CHECK (event_type IN ('LOGIN_ATTEMPT', 'PASSWORD_CHANGE', 'ROLE_CHANGE', 'DATA_EXPORT', 'UNAUTHORIZED_ACCESS')),
    user_id BIGINT,
    severity VARCHAR(20) DEFAULT 'LOW' CHECK (severity IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
    description TEXT NOT NULL,
    ip_address INET,
    user_agent TEXT,

    resolved BOOLEAN DEFAULT FALSE,
    resolved_by BIGINT,
    resolved_at TIMESTAMP,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id) REFERENCES core.users(id),
    FOREIGN KEY (resolved_by) REFERENCES core.users(id)
);

CREATE TABLE backup_logs (
    id BIGSERIAL PRIMARY KEY,
    backup_type VARCHAR(50) NOT NULL CHECK (backup_type IN ('FULL', 'INCREMENTAL', 'TRANSACTION_LOG')),
    backup_size_bytes BIGINT,
    backup_path TEXT,
    checksum VARCHAR(255),

    -- Status
    status VARCHAR(20) DEFAULT 'SUCCESS' CHECK (status IN ('SUCCESS', 'FAILED', 'PARTIAL')),
    error_message TEXT,

    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP
);

-- =============================================
-- REPORT SCHEMA - Reporting & Analytics
-- =============================================
SET search_path TO report;

CREATE TABLE report_templates (
    id BIGSERIAL PRIMARY KEY,
    template_code VARCHAR(100) UNIQUE NOT NULL,
    template_name VARCHAR(255) NOT NULL,
    description TEXT,
    report_type VARCHAR(50) NOT NULL CHECK (report_type IN ('LAND_OWNERSHIP', 'TAX_COLLECTION', 'TRANSACTION_ANALYTICS', 'DISPUTE_SUMMARY', 'SYSTEM_USAGE')),
    query_sql TEXT,
    parameters JSONB,
    output_format VARCHAR(20) DEFAULT 'PDF' CHECK (output_format IN ('PDF', 'EXCEL', 'CSV', 'HTML')),

    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,

    FOREIGN KEY (created_by) REFERENCES core.users(id)
);

CREATE TABLE generated_reports (
    id BIGSERIAL PRIMARY KEY,
    report_template_id BIGINT NOT NULL,
    report_name VARCHAR(255) NOT NULL,
    parameters_used JSONB,

    -- Output
    file_url TEXT,
    file_size BIGINT,
    generation_time_ms INTEGER,

    -- Status
    status VARCHAR(20) DEFAULT 'GENERATING' CHECK (status IN ('GENERATING', 'COMPLETED', 'FAILED')),
    error_message TEXT,

    requested_by BIGINT NOT NULL,
    requested_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,

    FOREIGN KEY (report_template_id) REFERENCES report_templates(id),
    FOREIGN KEY (requested_by) REFERENCES core.users(id)
);

CREATE TABLE analytics_dashboards (
    id BIGSERIAL PRIMARY KEY,
    dashboard_code VARCHAR(100) UNIQUE NOT NULL,
    dashboard_name VARCHAR(255) NOT NULL,
    description TEXT,
    layout_config JSONB NOT NULL,
    data_sources JSONB,

    is_active BOOLEAN DEFAULT TRUE,
    is_public BOOLEAN DEFAULT FALSE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,

    FOREIGN KEY (created_by) REFERENCES core.users(id)
);

CREATE TABLE kpi_metrics (
    id BIGSERIAL PRIMARY KEY,
    kpi_code VARCHAR(100) UNIQUE NOT NULL,
    kpi_name VARCHAR(255) NOT NULL,
    description TEXT,
    target_value DECIMAL(15, 2),
    current_value DECIMAL(15, 2),
    unit VARCHAR(50),

    -- Calculation
    calculation_formula TEXT,
    data_source VARCHAR(255),

    -- Tracking
    tracking_frequency VARCHAR(20) DEFAULT 'DAILY' CHECK (tracking_frequency IN ('HOURLY', 'DAILY', 'WEEKLY', 'MONTHLY')),
    last_calculated_at TIMESTAMP,

    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =============================================
-- INDEXES FOR PERFORMANCE
-- =============================================

-- Core schema indexes
CREATE INDEX CONCURRENTLY idx_users_nik ON core.users(nik);
CREATE INDEX CONCURRENTLY idx_users_email ON core.users(email);
CREATE INDEX CONCURRENTLY idx_users_blockchain ON core.users(blockchain_address);
CREATE INDEX CONCURRENTLY idx_land_parcels_certificate ON core.land_parcels(certificate_number);
CREATE INDEX CONCURRENTLY idx_land_parcels_nop ON core.land_parcels(nop);
CREATE INDEX CONCURRENTLY idx_land_parcels_owner_nik ON core.land_parcels(owner_nik);
CREATE INDEX CONCURRENTLY idx_land_parcels_geohash ON core.land_parcels(geohash);
CREATE INDEX CONCURRENTLY idx_land_parcels_location ON core.land_parcels(province_code, city_code, district_code, village_code);
CREATE INDEX CONCURRENTLY idx_ownership_land_id ON core.land_ownership_history(land_id);

-- Spatial schema indexes
CREATE INDEX CONCURRENTLY idx_land_surveys_land_id ON spatial.land_surveys(land_id);
CREATE INDEX CONCURRENTLY idx_land_surveys_status ON spatial.land_surveys(survey_status);
CREATE INDEX CONCURRENTLY idx_spatial_boundary ON spatial.land_surveys USING GIST(boundary_polygon);
CREATE INDEX CONCURRENTLY idx_spatial_references_land ON spatial.spatial_references(land_id);
CREATE INDEX CONCURRENTLY idx_survey_points_survey ON spatial.survey_points(survey_id);
CREATE INDEX CONCURRENTLY idx_elevation_coords ON spatial.elevation_data USING GIST(ST_SetSRID(ST_MakePoint(longitude, latitude), 4326));

-- Transaction schema indexes
CREATE INDEX CONCURRENTLY idx_transactions_land_id ON transaction.land_transactions(land_id);
CREATE INDEX CONCURRENTLY idx_transactions_status ON transaction.land_transactions(transaction_status);
CREATE INDEX CONCURRENTLY idx_transactions_dates ON transaction.land_transactions(created_at, completed_at);
CREATE INDEX CONCURRENTLY idx_mortgages_land_id ON transaction.land_mortgages(land_id);
CREATE INDEX CONCURRENTLY idx_mortgages_status ON transaction.land_mortgages(mortgage_status);
CREATE INDEX CONCURRENTLY idx_approval_requests_status ON transaction.approval_requests(status);

-- Tax schema indexes
CREATE INDEX CONCURRENTLY idx_taxes_land_id ON tax.land_taxes(land_id);
CREATE INDEX CONCURRENTLY idx_taxes_nop ON tax.land_taxes(nop);
CREATE INDEX CONCURRENTLY idx_taxes_status_due ON tax.land_taxes(payment_status, due_date);
CREATE INDEX CONCURRENTLY idx_taxes_year_type ON tax.land_taxes(tax_year, tax_type);

-- Legal schema indexes
CREATE INDEX CONCURRENTLY idx_documents_land_id ON legal.land_documents(land_id);
CREATE INDEX CONCURRENTLY idx_documents_type ON legal.land_documents(document_type);
CREATE INDEX CONCURRENTLY idx_disputes_land_id ON legal.land_disputes(land_id);
CREATE INDEX CONCURRENTLY idx_disputes_status ON legal.land_disputes(case_status);

-- Blockchain schema indexes
CREATE INDEX CONCURRENTLY idx_bc_tx_hash ON blockchain.blockchain_transactions(transaction_hash);
CREATE INDEX CONCURRENTLY idx_bc_tx_block ON blockchain.blockchain_transactions(block_number);
CREATE INDEX CONCURRENTLY idx_bc_tx_type ON blockchain.blockchain_transactions(transaction_type);
CREATE INDEX CONCURRENTLY idx_bc_tx_related ON blockchain.blockchain_transactions(related_entity_type, related_entity_id);
CREATE INDEX CONCURRENTLY idx_token_ownership_land ON blockchain.token_ownership(land_id);
CREATE INDEX CONCURRENTLY idx_token_ownership_owner ON blockchain.token_ownership(owner_address);

-- Audit schema indexes
CREATE INDEX CONCURRENTLY idx_audit_user ON audit.audit_logs(user_id);
CREATE INDEX CONCURRENTLY idx_audit_entity ON audit.audit_logs(entity_type, entity_id);
CREATE INDEX CONCURRENTLY idx_audit_created ON audit.audit_logs(created_at);
CREATE INDEX CONCURRENTLY idx_notifications_user ON audit.notifications(user_id);
CREATE INDEX CONCURRENTLY idx_notifications_read ON audit.notifications(is_read);

-- Integration schema indexes
CREATE INDEX CONCURRENTLY idx_api_logs_client ON integration.api_request_logs(client_id);
CREATE INDEX CONCURRENTLY idx_api_logs_created ON integration.api_request_logs(created_at);

-- Report schema indexes
CREATE INDEX CONCURRENTLY idx_reports_requested ON report.generated_reports(requested_at);
CREATE INDEX CONCURRENTLY idx_reports_status ON report.generated_reports(status);

-- =============================================
-- FUNCTIONS AND TRIGGERS
-- =============================================

-- Automatic updated_at timestamp function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply triggers to tables with updated_at
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON core.users FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_land_parcels_updated_at BEFORE UPDATE ON core.land_parcels FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_land_transactions_updated_at BEFORE UPDATE ON transaction.land_transactions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_land_mortgages_updated_at BEFORE UPDATE ON transaction.land_mortgages FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_land_taxes_updated_at BEFORE UPDATE ON tax.land_taxes FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_land_disputes_updated_at BEFORE UPDATE ON legal.land_disputes FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_token_ownership_updated_at BEFORE UPDATE ON blockchain.token_ownership FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to calculate polygon area
CREATE OR REPLACE FUNCTION spatial.calculate_polygon_area(polygon_geometry GEOMETRY)
RETURNS DECIMAL AS $$
BEGIN
    RETURN ST_Area(polygon_geometry::geography);
END;
$$ LANGUAGE plpgsql;

-- Function to generate land_id
CREATE OR REPLACE FUNCTION core.generate_land_id(province_code VARCHAR, city_code VARCHAR, sequence BIGINT)
RETURNS VARCHAR AS $$
BEGIN
    RETURN 'LT-' || province_code || '-' || city_code || '-' || TO_CHAR(CURRENT_DATE, 'YYYY') || '-' || LPAD(sequence::TEXT, 6, '0');
END;
$$ LANGUAGE plpgsql;

-- =============================================
-- INITIAL DATA POPULATION
-- =============================================

-- Insert default provinces
INSERT INTO core.provinces (code, name) VALUES
('31', 'DKI JAKARTA'),
('32', 'JAWA BARAT'),
('33', 'JAWA TENGAH'),
('34', 'DAERAH ISTIMEWA YOGYAKARTA'),
('35', 'JAWA TIMUR'),
('36', 'BANTEN'),
('51', 'BALI'),
('52', 'NUSA TENGGARA BARAT'),
('53', 'NUSA TENGGARA TIMUR');

-- Insert land types
INSERT INTO core.land_types (code, name, description) VALUES
('TANAH_PERUMAHAN', 'Tanah Perumahan', 'Tanah untuk permukiman dan perumahan'),
('TANAH_PERTANIAN', 'Tanah Pertanian', 'Tanah untuk usaha pertanian'),
('TANAH_PERKEBUNAN', 'Tanah Perkebunan', 'Tanah untuk usaha perkebunan'),
('TANAH_KOSONG', 'Tanah Kosong', 'Tanah belum dimanfaatkan'),
('TANAH_KOMERSIAL', 'Tanah Komersial', 'Tanah untuk usaha komersial'),
('TANAH_INDUSTRI', 'Tanah Industri', 'Tanah untuk kawasan industri');

-- Insert land right types
INSERT INTO core.land_right_types (code, name, description, duration_years) VALUES
('HAK_MILIK', 'Hak Milik', 'Hak turun-temurun, terkuat dan terpenuh', NULL),
('HGB', 'Hak Guna Bangunan', 'Hak untuk mendirikan bangunan', 30),
('HAK_PAKAI', 'Hak Pakai', 'Hak untuk menggunakan tanah', 25),
('HGU', 'Hak Guna Usaha', 'Hak untuk usaha di bidang pertanian, perkebunan', 35);

-- Insert default tax rules
INSERT INTO tax.tax_calculation_rules (rule_type, province_code, njoptkp_amount, effective_date, created_by) VALUES
('PBB', '31', 15000000, '2024-01-01', 1),
('PBB', '32', 12000000, '2024-01-01', 1),
('PBB', '33', 10000000, '2024-01-01', 1);

-- Insert system admin user (password: admin123)
INSERT INTO core.users (
    user_type, username, email, full_name,
    password_hash, salt, verification_status, is_active
) VALUES (
    'GOVERNMENT', 'admin', 'admin@bpn.go.id', 'System Administrator',
    crypt('admin123', gen_salt('bf')), gen_salt('bf'), 'VERIFIED', TRUE
);

-- =============================================
-- FINAL SETUP
-- =============================================

-- Reset search path
RESET search_path;

-- Create read-only user grants
GRANT SELECT ON ALL TABLES IN SCHEMA core TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA spatial TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA transaction TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA tax TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA legal TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA blockchain TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA integration TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA audit TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA report TO land_readonly;

-- Grant usage on sequences to application user
GRANT USAGE ON ALL SEQUENCES IN SCHEMA core TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA spatial TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA transaction TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA tax TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA legal TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA blockchain TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA integration TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA audit TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA report TO land_app_user;

-- Update statistics
ANALYZE;

-- Log completion
\echo '============================================='
\echo 'BLOCKCHAIN LAND SYSTEM DATABASE INITIALIZED'
\echo '============================================='
\echo 'Database: blockchain_land_system'
\echo 'Schemas: 9 (core, spatial, transaction, tax, legal, blockchain, integration, audit, report)'
\echo 'Tables: 57'
\echo 'Users: land_admin, land_app_user, land_readonly'
\echo 'Extensions: postgis, uuid-ossp, pgcrypto, btree_gist, tablefunc'
\echo '============================================='
