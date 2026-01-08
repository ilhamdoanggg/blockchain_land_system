-- =============================================
-- Indexes and Constraints
-- =============================================

-- Core schema indexes
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_users_nik ON core.users(nik);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_users_email ON core.users(email);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_land_parcels_certificate ON core.land_parcels(certificate_number);

-- Spatial schema indexes
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_land_surveys_land_id ON spatial.land_surveys(land_id);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_spatial_boundary ON spatial.land_surveys USING GIST(boundary_polygon);

-- Transaction schema indexes
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transactions_land_id ON transaction.land_transactions(land_id);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transactions_status ON transaction.land_transactions(transaction_status);

-- Tax schema indexes
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_taxes_land_id ON tax.land_taxes(land_id);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_taxes_nop ON tax.land_taxes(nop);

-- Update statistics
ANALYZE;

-- Create application roles
CREATE ROLE IF NOT EXISTS land_app_user WITH LOGIN PASSWORD 'land_app_pass123';
CREATE ROLE IF NOT EXISTS land_readonly WITH LOGIN PASSWORD 'land_readonly_pass123';

-- Grant permissions
GRANT CONNECT ON DATABASE blockchain_land_system TO land_app_user, land_readonly;

GRANT USAGE ON SCHEMA core TO land_app_user, land_readonly;
GRANT USAGE ON SCHEMA spatial TO land_app_user, land_readonly;
GRANT USAGE ON SCHEMA transaction TO land_app_user, land_readonly;
GRANT USAGE ON SCHEMA tax TO land_app_user, land_readonly;
GRANT USAGE ON SCHEMA legal TO land_app_user, land_readonly;
GRANT USAGE ON SCHEMA blockchain TO land_app_user, land_readonly;
GRANT USAGE ON SCHEMA integration TO land_app_user, land_readonly;
GRANT USAGE ON SCHEMA audit TO land_app_user, land_readonly;
GRANT USAGE ON SCHEMA report TO land_app_user, land_readonly;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA core TO land_app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA spatial TO land_app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA transaction TO land_app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA tax TO land_app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA legal TO land_app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA blockchain TO land_app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA integration TO land_app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA audit TO land_app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA report TO land_app_user;

GRANT SELECT ON ALL TABLES IN SCHEMA core TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA spatial TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA transaction TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA tax TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA legal TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA blockchain TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA integration TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA audit TO land_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA report TO land_readonly;

GRANT USAGE ON ALL SEQUENCES IN SCHEMA core TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA spatial TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA transaction TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA tax TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA legal TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA blockchain TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA integration TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA audit TO land_app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA report TO land_app_user;
