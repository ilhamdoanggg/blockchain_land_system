-- =============================================
-- blockchain-schema.sql
-- Blockchain Specific Tables & Analytics
-- Untuk TimescaleDB (Blockchain Database)
-- =============================================

-- Enable required extensions untuk TimescaleDB
CREATE EXTENSION IF NOT EXISTS timescaledb;
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =============================================
-- BLOCKCHAIN TRANSACTION ANALYTICS (Time-series)
-- =============================================

-- Tabel utama untuk analytics transaksi blockchain (hypertable)
CREATE TABLE blockchain_transaction_metrics (
    time TIMESTAMPTZ NOT NULL,
    transaction_hash VARCHAR(66),
    block_number BIGINT,

    -- Metric data
    transaction_type VARCHAR(50) NOT NULL,
    gas_used BIGINT,
    gas_price_gwei DECIMAL(10, 2),
    transaction_fee_eth DECIMAL(20, 10),
    confirmation_time_seconds INTEGER,

    -- Network metrics
    network_congestion DECIMAL(5, 4),
    base_fee_gwei DECIMAL(10, 2),

    -- Smart contract metrics
    contract_address VARCHAR(42),
    function_name VARCHAR(100),

    -- Business context
    land_id VARCHAR(50),
    user_address VARCHAR(42),

    -- Status
    status VARCHAR(20) DEFAULT 'SUCCESS',
    error_reason TEXT
);

-- Convert to hypertable untuk time-series performance
SELECT create_hypertable(
    'blockchain_transaction_metrics',
    'time',
    chunk_time_interval => INTERVAL '1 day'
);

-- Compression untuk data historis
ALTER TABLE blockchain_transaction_metrics SET (
    timescaledb.compress,
    timescaledb.compress_orderby = 'time DESC'
);
-- Kompresi untuk Smart Contract Events (biasanya sangat besar)
ALTER TABLE contract_event_analytics SET (
    timescaledb.compress,
    timescaledb.compress_orderby = 'time DESC',
    timescaledb.compress_segmentby = 'contract_address' -- Segmentasi per kontrak agar akses cepat
);
SELECT add_compression_policy('contract_event_analytics', INTERVAL '7 days');

-- Kompresi untuk Token Ownership
ALTER TABLE token_ownership_history SET (
    timescaledb.compress,
    timescaledb.compress_orderby = 'time DESC',
    timescaledb.compress_segmentby = 'token_id'
);
SELECT add_compression_policy('token_ownership_history', INTERVAL '7 days');
SELECT add_compression_policy('blockchain_transaction_metrics', INTERVAL '7 days');

-- =============================================
-- BLOCKCHAIN NETWORK ANALYTICS
-- =============================================

-- Tabel untuk metrics jaringan blockchain
CREATE TABLE blockchain_network_metrics (
    time TIMESTAMPTZ NOT NULL,
    block_number BIGINT NOT NULL,

    -- Block metrics
    block_gas_used BIGINT,
    block_gas_limit BIGINT,
    block_size_bytes INTEGER,
    transaction_count INTEGER,

    -- Network health
    average_gas_price_gwei DECIMAL(10, 2),
    pending_transactions INTEGER,
    network_hash_rate DECIMAL(15, 2),

    -- Node metrics
    active_nodes INTEGER,
    sync_status VARCHAR(20)
);

SELECT create_hypertable('blockchain_network_metrics', 'time');

-- =============================================
-- SMART CONTRACT PERFORMANCE ANALYTICS
-- =============================================

CREATE TABLE smart_contract_metrics (
    time TIMESTAMPTZ NOT NULL,
    contract_address VARCHAR(42) NOT NULL,
    contract_name VARCHAR(100),

    -- Usage metrics
    transaction_count INTEGER DEFAULT 0,
    unique_users INTEGER DEFAULT 0,
    gas_consumed BIGINT DEFAULT 0,

    -- Function call metrics
    function_calls JSONB, -- {function_name: count}

    -- Error metrics
    failed_transactions INTEGER DEFAULT 0,
    common_errors JSONB,

    -- Cost metrics
    total_gas_cost_eth DECIMAL(20, 10) DEFAULT 0
);

SELECT create_hypertable('smart_contract_metrics', 'time');

-- =============================================
-- TOKEN ANALYTICS & OWNERSHIP TRACKING
-- =============================================

-- Tracking kepemilikan token tanah (NFT)
CREATE TABLE token_ownership_history (
    time TIMESTAMPTZ NOT NULL,
    token_id VARCHAR(100) NOT NULL,
    land_id VARCHAR(50) NOT NULL,

    -- Ownership transfer
    from_address VARCHAR(42),
    to_address VARCHAR(42) NOT NULL,
    transaction_hash VARCHAR(66) NOT NULL,

    -- Transfer context
    transfer_type VARCHAR(50), -- MINT, TRANSFER, BURN
    transfer_value_eth DECIMAL(20, 10),

    -- Metadata snapshot
    token_metadata JSONB,
    block_number BIGINT NOT NULL
);

SELECT create_hypertable('token_ownership_history', 'time');

-- Current token ownership (materialized view)
CREATE TABLE current_token_ownership (
    token_id VARCHAR(100) PRIMARY KEY,
    land_id VARCHAR(50) NOT NULL,
    owner_address VARCHAR(42) NOT NULL,
    acquired_time TIMESTAMPTZ NOT NULL,
    acquisition_tx_hash VARCHAR(66) NOT NULL,

    -- Historical data
    previous_owners INTEGER DEFAULT 1,
    total_transfers INTEGER DEFAULT 1,

    -- Metadata
    token_uri TEXT,
    metadata JSONB,

    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- =============================================
-- GAS PRICE OPTIMIZATION ANALYTICS
-- =============================================

CREATE TABLE gas_price_optimization (
    time TIMESTAMPTZ NOT NULL,

    -- Gas price data
    slow_gas_price_gwei DECIMAL(10, 2),
    standard_gas_price_gwei DECIMAL(10, 2),
    fast_gas_price_gwei DECIMAL(10, 2),
    instant_gas_price_gwei DECIMAL(10, 2),

    -- Base fee data (EIP-1559)
    base_fee_gwei DECIMAL(10, 2),
    max_priority_fee_gwei DECIMAL(10, 2),

    -- Network conditions
    block_utilization DECIMAL(5, 4), -- % of gas limit used
    pending_tx_count INTEGER,

    -- Recommendation
    recommended_gas_price_gwei DECIMAL(10, 2),
    estimated_confirmation_mins DECIMAL(5, 2)
);

SELECT create_hypertable('gas_price_optimization', 'time');

-- =============================================
-- BLOCKCHAIN COST ANALYTICS
-- =============================================

CREATE TABLE blockchain_cost_analytics (
    time TIMESTAMPTZ NOT NULL,
    period_type VARCHAR(20) DEFAULT 'DAILY', -- DAILY, WEEKLY, MONTHLY

    -- Cost breakdown
    total_transaction_fees_eth DECIMAL(20, 10),
    average_transaction_fee_eth DECIMAL(20, 10),
    max_transaction_fee_eth DECIMAL(20, 10),

    -- Per transaction type
    land_registration_cost_eth DECIMAL(20, 10),
    ownership_transfer_cost_eth DECIMAL(20, 10),
    tax_payment_cost_eth DECIMAL(20, 10),

    -- Volume metrics
    transaction_count INTEGER,
    unique_users_count INTEGER,

    -- Fiat conversion (jika ada)
    eth_to_idr_rate DECIMAL(15, 2),
    total_cost_idr DECIMAL(20, 2)
);

SELECT create_hypertable('blockchain_cost_analytics', 'time');

-- =============================================
-- SMART CONTRACT EVENT ANALYTICS
-- =============================================

CREATE TABLE contract_event_analytics (
    time TIMESTAMPTZ NOT NULL,
    contract_address VARCHAR(42) NOT NULL,
    event_name VARCHAR(100) NOT NULL,
    transaction_hash VARCHAR(66) NOT NULL,

    -- Event data
    event_data JSONB NOT NULL,
    log_index INTEGER NOT NULL,
    block_number BIGINT NOT NULL,

    -- Business context
    land_id VARCHAR(50),
    user_address VARCHAR(42),
    related_entity_type VARCHAR(50),
    related_entity_id VARCHAR(100)
);

SELECT create_hypertable('contract_event_analytics', 'time');

-- =============================================
-- BLOCKCHAIN SECURITY & ANOMALY DETECTION
-- =============================================

CREATE TABLE security_events_analytics (
    time TIMESTAMPTZ NOT NULL,
    event_type VARCHAR(50) NOT NULL,
    severity VARCHAR(20) DEFAULT 'LOW', -- LOW, MEDIUM, HIGH, CRITICAL

    -- Event details
    description TEXT NOT NULL,
    transaction_hash VARCHAR(66),
    user_address VARCHAR(42),
    contract_address VARCHAR(42),

    -- Detection metrics
    confidence_score DECIMAL(5, 4),
    anomaly_score DECIMAL(5, 4),

    -- Response
    auto_responded BOOLEAN DEFAULT FALSE,
    response_action VARCHAR(100),
    investigator_notes TEXT
);

SELECT create_hypertable('security_events_analytics', 'time');

-- =============================================
-- NODE PERFORMANCE MONITORING
-- =============================================

CREATE TABLE node_performance_metrics (
    time TIMESTAMPTZ NOT NULL,
    node_id VARCHAR(100) NOT NULL,
    node_type VARCHAR(20) NOT NULL,

    -- Performance metrics
    cpu_usage_percent DECIMAL(5, 2),
    memory_usage_percent DECIMAL(5, 2),
    disk_usage_percent DECIMAL(5, 2),
    network_bandwidth_mbps DECIMAL(10, 2),

    -- Blockchain sync
    blocks_behind INTEGER,
    sync_status VARCHAR(20),
    last_block_number BIGINT,

    -- Connection metrics
    active_connections INTEGER,
    request_latency_ms DECIMAL(10, 2),

    -- Health status
    health_status VARCHAR(20) DEFAULT 'HEALTHY'
);

SELECT create_hypertable('node_performance_metrics', 'time');

-- =============================================
-- PRICE FEED & ORACLE DATA
-- =============================================

CREATE TABLE price_feed_data (
    time TIMESTAMPTZ NOT NULL,
    asset_pair VARCHAR(20) NOT NULL, -- ETH/USD, ETH/IDR
    price DECIMAL(15, 6) NOT NULL,
    source VARCHAR(50) NOT NULL, -- CHAINLINK, BINANCE, COINGECKO

    -- Volume & liquidity
    volume_24h DECIMAL(20, 2),
    price_change_24h DECIMAL(10, 4),

    -- Oracle specific
    round_id BIGINT,
    oracle_address VARCHAR(42)
);

SELECT create_hypertable('price_feed_data', 'time');

-- =============================================
-- USER BEHAVIOR ANALYTICS ON BLOCKCHAIN
-- =============================================

CREATE TABLE user_blockchain_behavior (
    time TIMESTAMPTZ NOT NULL,
    user_address VARCHAR(42) NOT NULL,

    -- Activity metrics
    transaction_count INTEGER DEFAULT 0,
    gas_spent_eth DECIMAL(20, 10) DEFAULT 0,
    first_transaction_time TIMESTAMPTZ,
    last_transaction_time TIMESTAMPTZ,

    -- Behavior patterns
    preferred_gas_price_gwei DECIMAL(10, 2),
    average_transaction_value_eth DECIMAL(20, 10),
    most_used_functions JSONB,

    -- Risk assessment
    risk_score DECIMAL(5, 4) DEFAULT 0.5,
    suspicious_activity_count INTEGER DEFAULT 0
);

SELECT create_hypertable('user_blockchain_behavior', 'time');

-- =============================================
-- AGGREGATED DAILY ANALYTICS
-- =============================================

CREATE TABLE daily_blockchain_analytics (
    date DATE PRIMARY KEY,

    -- Volume metrics
    total_transactions INTEGER DEFAULT 0,
    successful_transactions INTEGER DEFAULT 0,
    failed_transactions INTEGER DEFAULT 0,

    -- User metrics
    active_users INTEGER DEFAULT 0,
    new_users INTEGER DEFAULT 0,

    -- Cost metrics
    total_gas_used_eth DECIMAL(20, 10) DEFAULT 0,
    average_gas_price_gwei DECIMAL(10, 2),
    total_transaction_fees_eth DECIMAL(20, 10) DEFAULT 0,

    -- Performance metrics
    average_confirmation_time_seconds DECIMAL(10, 2),
    success_rate DECIMAL(5, 4),

    -- Business metrics
    land_registrations INTEGER DEFAULT 0,
    ownership_transfers INTEGER DEFAULT 0,
    tax_payments INTEGER DEFAULT 0,

    -- Network health
    network_utilization DECIMAL(5, 4),
    average_block_time_seconds DECIMAL(10, 2)
);

-- =============================================
-- CONTINUOUS AGGREGATES (TimescaleDB feature)
-- =============================================

-- Daily aggregation of transaction metrics
CREATE MATERIALIZED VIEW daily_transaction_metrics
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('1 day', time) AS day,
    transaction_type,
    COUNT(*) as transaction_count,
    AVG(gas_used) as avg_gas_used,
    AVG(gas_price_gwei) as avg_gas_price,
    AVG(confirmation_time_seconds) as avg_confirmation_time,
    SUM(transaction_fee_eth) as total_fees_eth,
    COUNT(*) FILTER (WHERE status = 'SUCCESS') as success_count,
    COUNT(*) FILTER (WHERE status != 'SUCCESS') as failure_count
FROM blockchain_transaction_metrics
GROUP BY day, transaction_type
WITH NO DATA;

-- Enable automatic refresh
SELECT add_continuous_aggregate_policy('daily_transaction_metrics',
    start_offset => INTERVAL '1 hour',
    end_offset => INTERVAL '10 minutes',
    schedule_interval => INTERVAL '1 hour');

-- Weekly user activity aggregation
CREATE MATERIALIZED VIEW weekly_user_activity
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('1 week', time) AS week,
    user_address,
    COUNT(*) as transaction_count,
    SUM(gas_spent_eth) as total_gas_spent,
    COUNT(DISTINCT DATE(time)) as active_days
FROM user_blockchain_behavior
GROUP BY week, user_address
WITH NO DATA;

SELECT add_continuous_aggregate_policy('weekly_user_activity',
    start_offset => INTERVAL '1 day',
    end_offset => INTERVAL '1 hour',
    schedule_interval => INTERVAL '1 day');

-- =============================================
-- INDEXES FOR PERFORMANCE
-- =============================================

-- Blockchain transaction metrics indexes
CREATE INDEX CONCURRENTLY idx_btm_time_type ON blockchain_transaction_metrics (time, transaction_type);
CREATE INDEX CONCURRENTLY idx_btm_land_id ON blockchain_transaction_metrics (land_id);
CREATE INDEX CONCURRENTLY idx_btm_user_address ON blockchain_transaction_metrics (user_address);
CREATE INDEX CONCURRENTLY idx_btm_block_number ON blockchain_transaction_metrics (block_number);

-- Token ownership history indexes
CREATE INDEX CONCURRENTLY idx_toh_time_token ON token_ownership_history (time, token_id);
CREATE INDEX CONCURRENTLY idx_toh_land_id ON token_ownership_history (land_id);
CREATE INDEX CONCURRENTLY idx_toh_owner ON token_ownership_history (to_address);

-- Smart contract metrics indexes
CREATE INDEX CONCURRENTLY idx_scm_contract_time ON smart_contract_metrics (contract_address, time);
CREATE INDEX CONCURRENTLY idx_scm_time ON smart_contract_metrics (time);

-- Network metrics indexes
CREATE INDEX CONCURRENTLY idx_bnm_time ON blockchain_network_metrics (time);
CREATE INDEX CONCURRENTLY idx_bnm_block ON blockchain_network_metrics (block_number);

-- User behavior indexes
CREATE INDEX CONCURRENTLY idx_ubb_user_time ON user_blockchain_behavior (user_address, time);
CREATE INDEX CONCURRENTLY idx_ubb_time ON user_blockchain_behavior (time);

-- Security events indexes
CREATE INDEX CONCURRENTLY idx_sea_time_severity ON security_events_analytics (time, severity);
CREATE INDEX CONCURRENTLY idx_sea_type ON security_events_analytics (event_type);

-- Node performance indexes
CREATE INDEX CONCURRENTLY idx_npm_node_time ON node_performance_metrics (node_id, time);
CREATE INDEX CONCURRENTLY idx_npm_health ON node_performance_metrics (health_status, time);

-- =============================================
-- FUNCTIONS FOR DATA MANAGEMENT
-- =============================================

-- -- Function untuk membersihkan data lama
-- CREATE OR REPLACE FUNCTION cleanup_old_blockchain_data(retention_months INTEGER DEFAULT 12)
-- RETURNS VOID AS $$
-- BEGIN
--     DELETE FROM blockchain_transaction_metrics
--     WHERE time < NOW() - (retention_months || ' months')::INTERVAL;

--     DELETE FROM blockchain_network_metrics
--     WHERE time < NOW() - (retention_months || ' months')::INTERVAL;

--     RAISE NOTICE 'Cleaned up blockchain data older than % months', retention_months;
-- END;
-- $$ LANGUAGE plpgsql;
-- Otomatis hapus data transaksi yang lebih lama dari 1 tahun
SELECT add_retention_policy('blockchain_transaction_metrics', INTERVAL '1 year');

-- Otomatis hapus data network metrics yang lebih lama dari 1 tahun
SELECT add_retention_policy('blockchain_network_metrics', INTERVAL '1 year');

-- Dan seterusnya untuk tabel lain...
-- Function untuk update daily analytics
CREATE OR REPLACE FUNCTION update_daily_analytics()
RETURNS VOID AS $$
BEGIN
    INSERT INTO daily_blockchain_analytics (
        date, total_transactions, successful_transactions, failed_transactions,
        active_users, total_gas_used_eth, average_gas_price_gwei
    )
    SELECT
        DATE(time) as analytics_date,
        COUNT(*) as total_tx,
        COUNT(*) FILTER (WHERE status = 'SUCCESS') as success_tx,
        COUNT(*) FILTER (WHERE status != 'SUCCESS') as failed_tx,
        COUNT(DISTINCT user_address) as active_users,
        SUM(gas_used * gas_price_gwei / 1e9) as total_gas_eth,
        AVG(gas_price_gwei) as avg_gas_price
    FROM blockchain_transaction_metrics
    WHERE time >= CURRENT_DATE - INTERVAL '1 day'
    GROUP BY DATE(time)
    ON CONFLICT (date) DO UPDATE SET
        total_transactions = EXCLUDED.total_transactions,
        successful_transactions = EXCLUDED.successful_transactions,
        failed_transactions = EXCLUDED.failed_transactions,
        active_users = EXCLUDED.active_users,
        total_gas_used_eth = EXCLUDED.total_gas_used_eth,
        average_gas_price_gwei = EXCLUDED.average_gas_price_gwei;
END;
$$ LANGUAGE plpgsql;

-- =============================================
-- SCHEDULED JOBS (jika menggunakan pg_cron)
-- =============================================

-- Uncomment jika pg_cron extension tersedia
/*
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- Schedule daily analytics update
SELECT cron.schedule('update-daily-analytics', '0 2 * * *',
    'SELECT update_daily_analytics();');

-- Schedule monthly data cleanup
SELECT cron.schedule('cleanup-old-data', '0 3 1 * *',
    'SELECT cleanup_old_blockchain_data(12);');
*/

-- =============================================
-- SAMPLE DATA FOR TESTING (Optional)
-- =============================================

-- Insert sample network metrics
INSERT INTO blockchain_network_metrics (time, block_number, transaction_count, average_gas_price_gwei)
VALUES
    (NOW() - INTERVAL '1 hour', 19283746, 145, 25.7),
    (NOW() - INTERVAL '30 minutes', 19283747, 152, 26.1),
    (NOW(), 19283748, 138, 24.9);

-- Insert sample gas price data
INSERT INTO gas_price_optimization (time, slow_gas_price_gwei, standard_gas_price_gwei, fast_gas_price_gwei, base_fee_gwei)
VALUES
    (NOW(), 22.5, 25.7, 29.3, 15.2);


    -- =============================================
    -- AUTOMATED DATA MANAGEMENT (NATIVE TIMESCALEDB)
    -- =============================================

    -- 1. RETENTION POLICIES (Gantikan function manual cleanup)
    -- Menghapus partisi (chunks) lama secara instan tanpa VACUUM overhead

    -- Keep detailed transaction data for 1 year
    SELECT add_retention_policy('blockchain_transaction_metrics', INTERVAL '1 year');

    -- Keep network metrics for 2 years (lighter data)
    SELECT add_retention_policy('blockchain_network_metrics', INTERVAL '2 years');

    -- Keep security logs for 5 years (audit requirement)
    SELECT add_retention_policy('security_events_analytics', INTERVAL '5 years');

    -- Keep detailed contract events for 6 months
    SELECT add_retention_policy('contract_event_analytics', INTERVAL '6 months');


    -- 2. EXTENDED COMPRESSION POLICIES (Hemat storage 90%+)

    -- Compress Contract Events
    ALTER TABLE contract_event_analytics SET (
        timescaledb.compress,
        timescaledb.compress_orderby = 'time DESC',
        timescaledb.compress_segmentby = 'contract_address'
    );
    SELECT add_compression_policy('contract_event_analytics', INTERVAL '7 days');

    -- Compress Network Metrics
    ALTER TABLE blockchain_network_metrics SET (
        timescaledb.compress,
        timescaledb.compress_orderby = 'time DESC'
    );
    SELECT add_compression_policy('blockchain_network_metrics', INTERVAL '30 days');


    -- =============================================
    -- HELPER VIEW (Optional tapi berguna)
    -- =============================================

    -- View untuk melihat status kompresi dan ukuran tabel
    CREATE OR REPLACE VIEW system_storage_stats AS
    SELECT
        hypertable_name,
        total_bytes / 1024 / 1024 as total_size_mb,
        compressed_total_bytes / 1024 / 1024 as compressed_size_mb,
        100 - (compressed_total_bytes::numeric / nullif(total_bytes, 0) * 100) as compression_ratio_pct
    FROM timescaledb_information.hypertables;
-- =============================================
-- FINAL SETUP
-- =============================================

-- Update statistics
ANALYZE;

-- Grant permissions
GRANT USAGE ON SCHEMA public TO blockchain_user;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA public TO blockchain_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO blockchain_user;

-- Log completion
\echo '============================================='
\echo 'BLOCKCHAIN ANALYTICS SCHEMA INITIALIZED'
\echo '============================================='
\echo 'Hypertables created:'
\echo '- blockchain_transaction_metrics'
\echo '- blockchain_network_metrics'
\echo '- smart_contract_metrics'
\echo '- token_ownership_history'
\echo '- gas_price_optimization'
\echo '- blockchain_cost_analytics'
\echo '- contract_event_analytics'
\echo '- security_events_analytics'
\echo '- node_performance_metrics'
\echo '- price_feed_data'
\echo '- user_blockchain_behavior'
\echo '============================================='
\echo 'Continuous aggregates:'
\echo '- daily_transaction_metrics'
\echo '- weekly_user_activity'
\echo '============================================='
