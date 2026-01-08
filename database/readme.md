## Single Database dengan Multiple Schemas
```

📦 Database Cluster

├── 🗃️ land_core_db (PostgreSQL + PostGIS)
├── 🗃️ land_transaction_db (PostgreSQL)
├── 🗃️ land_spatial_db (PostgreSQL + PostGIS)
├── 🗃️ land_tax_db (PostgreSQL)
├── 🗃️ land_audit_db (PostgreSQL)
└── 🗃️ land_blockchain_db (TimescaleDB untuk analytics)
```

### DETAIL SCHEMA ORGANIZATION

- Schema 1: core - Data Inti

```sql
-- Dalam schema 'core'
SET search_path TO core;
-- Tables:
-- ✅ users
-- ✅ user_roles
-- ✅ land_parcels
-- ✅ land_ownership_history
-- ✅ provinces, cities, districts, villages
-- ✅ land_types, land_right_types
```

- Schema 2: spatial - Data Geospasial

```sql
-- Dalam schema 'spatial'
SET search_path TO spatial;
-- Tables:
-- ✅ land_surveys
-- ✅ spatial_references
-- ✅ land_boundaries (jika dipisah)
-- ✅ survey_points
-- ✅ spatial_indexes
```

- Schema 3: transaction - Transaksi Bisnis

```sql
-- Dalam schema 'transaction'
SET search_path TO transaction;
-- Tables:
-- ✅ land_transactions
-- ✅ land_mortgages
-- ✅ mortgage_payments
-- ✅ approval_workflows
-- ✅ approval_requests
-- ✅ approval_steps
```

- Schema 4: tax - Sistem Perpajakan

```sql
-- Dalam schema 'tax'
SET search_path TO tax;
-- Tables:
-- ✅ land_taxes
-- ✅ tax_payment_details
-- ✅ tax_calculation_rules
-- ✅ tax_payments
-- ✅ tax_sync_logs
```

- Schema 5: legal - Data Hukum

```sql
-- Dalam schema 'legal'
SET search_path TO legal;
-- Tables:
-- ✅ land_documents
-- ✅ land_disputes
-- ✅ land_valuations
-- ✅ legal_cases
```

- Schema 6: blockchain - Data Blockchain

```sql
-- Dalam schema 'blockchain'
SET search_path TO blockchain;
-- Tables:
-- ✅ blockchain_transactions
-- ✅ smart_contract_logs
-- ✅ token_ownership
-- ✅ network_nodes
-- ✅ gas_price_history
```

- Schema 7: integration - Integrasi Eksternal

```sql

-- Dalam schema 'integration'
SET search_path TO integration;
-- Tables:
-- ✅ api_integrations
-- ✅ api_request_logs
-- ✅ external_system_sync
-- ✅ data_sync_status

```

- Schema 8: audit - Audit & Monitoring

```sql
-- Dalam schema 'audit'
SET search_path TO audit;
-- Tables:
-- ✅ audit_logs
-- ✅ system_config
-- ✅ notifications
-- ✅ notification_templates
-- ✅ data_checksums
-- ✅ performance_metrics
```

- Schema 9: report - Reporting & Analytics

```sql
-- Dalam schema 'report'
SET search_path TO report;
-- Tables:
-- ✅ report_templates
-- ✅ generated_reports
-- ✅ analytics_dashboards
-- ✅ kpi_metrics
```

  
```mermaid
pie
title Distribusi Tabel per Schema
"Core (12 tables)" : 12
"Transaction (8 tables)" : 8
"Tax (7 tables)" : 7
"Legal (6 tables)" : 6
"Spatial (5 tables)" : 5
"Blockchain (5 tables)" : 5
"Audit (6 tables)" : 6
"Integration (4 tables)" : 4
"Report (4 tables)" : 4
```


## STORAGE ESTIMATION
