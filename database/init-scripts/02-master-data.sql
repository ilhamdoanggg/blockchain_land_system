-- =============================================
-- Master Data Initialization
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
('53', 'NUSA TENGGARA TIMUR')
ON CONFLICT (code) DO NOTHING;

-- Insert land types
INSERT INTO core.land_types (code, name, description) VALUES
('TANAH_PERUMAHAN', 'Tanah Perumahan', 'Tanah untuk permukiman dan perumahan'),
('TANAH_PERTANIAN', 'Tanah Pertanian', 'Tanah untuk usaha pertanian'),
('TANAH_PERKEBUNAN', 'Tanah Perkebunan', 'Tanah untuk usaha perkebunan'),
('TANAH_KOSONG', 'Tanah Kosong', 'Tanah belum dimanfaatkan'),
('TANAH_KOMERSIAL', 'Tanah Komersial', 'Tanah untuk usaha komersial'),
('TANAH_INDUSTRI', 'Tanah Industri', 'Tanah untuk kawasan industri')
ON CONFLICT (code) DO NOTHING;

-- Insert land right types
INSERT INTO core.land_right_types (code, name, description, duration_years) VALUES
('HAK_MILIK', 'Hak Milik', 'Hak turun-temurun, terkuat dan terpenuh', NULL),
('HGB', 'Hak Guna Bangunan', 'Hak untuk mendirikan bangunan', 30),
('HAK_PAKAI', 'Hak Pakai', 'Hak untuk menggunakan tanah', 25),
('HGU', 'Hak Guna Usaha', 'Hak untuk usaha di bidang pertanian, perkebunan', 35)
ON CONFLICT (code) DO NOTHING;

-- Insert system admin user (password: admin123)
INSERT INTO core.users (
    id, user_type, username, email, full_name,
    password_hash, salt, verification_status, is_active
) VALUES (
    1, 'GOVERNMENT', 'admin', 'admin@bpn.go.id', 'System Administrator',
    crypt('admin123', gen_salt('bf')), gen_salt('bf'), 'VERIFIED', TRUE
) ON CONFLICT (id) DO NOTHING;

-- Insert tax calculation rules
INSERT INTO tax.tax_calculation_rules (id, rule_type, province_code, njoptkp_amount, effective_date, created_by) VALUES
(1, 'PBB', '31', 15000000, '2024-01-01', 1),
(2, 'PBB', '32', 12000000, '2024-01-01', 1),
(3, 'PBB', '33', 10000000, '2024-01-01', 1)
ON CONFLICT (id) DO NOTHING;

SELECT setval('core.users_id_seq', (SELECT MAX(id) FROM core.users));
SELECT setval('tax.tax_calculation_rules_id_seq', (SELECT MAX(id) FROM tax.tax_calculation_rules));
