-- One-time baseline when your database already has tables from migrations 0000–0004
-- but public.__drizzle_migrations is empty (drizzle-kit would try to replay 0000 and fail with "already exists").
--
-- Preconditions (verify before running):
--   - SELECT COUNT(*) FROM public.__drizzle_migrations;  → 0
--   - Tables users, products, orders, order_items, payments exist and match those migrations.
--
-- Then run:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f scripts/baseline-drizzle-migrations.sql
--
-- Hashes are SHA-256 of each migration file body (same as drizzle-orm readMigrationFiles).

INSERT INTO public.__drizzle_migrations (hash, created_at) VALUES
('191270c020b37d9d96a28ab786a4adf8de40776cc9f2b3c50c4c879d4673121b', 1774170857738),
('40ff4c01325bcdcbb85b8f049a2b65f36cba076b00f607cd1a83546bc3e4d1b7', 1774170927838),
('be9ad23ba1d360ba492ea6775f19907c2fd42738622b3e640fbf379018e2cf35', 1774170959642),
('d0d58917ca38bfa43c7d39db3001654ce3f18dafda6649b70d55290778f07c7c', 1774171005566),
('4957d5a64b119f33ac9f45f2a1fffcb1062b42dca77d0f86d3b0ce30cb4c4442', 1774171043668);
