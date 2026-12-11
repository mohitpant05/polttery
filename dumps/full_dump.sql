--
-- PostgreSQL database dump
--

\restrict 1VD4RHj1Vo6Wcq2WjrbLN5yVrhFaq9qsHmgOcKFxlKxgyFICsxBD9Ynt6PvkMKo

-- Dumped from database version 17.12
-- Dumped by pg_dump version 17.12

DO $$ BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'farmops_app') THEN
    CREATE ROLE farmops_app NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;
  END IF;
END $$;

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

DROP POLICY IF EXISTS tenant_isolation ON public.veterinarian_visits;
DROP POLICY IF EXISTS tenant_isolation ON public.vaccines;
DROP POLICY IF EXISTS tenant_isolation ON public.vaccination_schedules;
DROP POLICY IF EXISTS tenant_isolation ON public.vaccination_records;
DROP POLICY IF EXISTS tenant_isolation ON public.user_assignments;
DROP POLICY IF EXISTS tenant_isolation ON public.units_of_measure;
DROP POLICY IF EXISTS tenant_isolation ON public.unit_conversions;
DROP POLICY IF EXISTS tenant_isolation ON public.tenants;
DROP POLICY IF EXISTS tenant_isolation ON public.tenant_memberships;
DROP POLICY IF EXISTS tenant_isolation ON public.tax_codes;
DROP POLICY IF EXISTS tenant_isolation ON public.suppliers;
DROP POLICY IF EXISTS tenant_isolation ON public.stock_movements;
DROP POLICY IF EXISTS tenant_isolation ON public.sessions;
DROP POLICY IF EXISTS tenant_isolation ON public.roles;
DROP POLICY IF EXISTS tenant_isolation ON public.purchase_orders;
DROP POLICY IF EXISTS tenant_isolation ON public.purchase_order_lines;
DROP POLICY IF EXISTS tenant_isolation ON public.payments;
DROP POLICY IF EXISTS tenant_isolation ON public.owner_dashboard_snapshot;
DROP POLICY IF EXISTS tenant_isolation ON public.mortality_records;
DROP POLICY IF EXISTS tenant_isolation ON public.medicines;
DROP POLICY IF EXISTS tenant_isolation ON public.medicine_usage;
DROP POLICY IF EXISTS tenant_isolation ON public.legal_entities;
DROP POLICY IF EXISTS tenant_isolation ON public.journal_lines;
DROP POLICY IF EXISTS tenant_isolation ON public.journal_entries;
DROP POLICY IF EXISTS tenant_isolation ON public.inventory_lots;
DROP POLICY IF EXISTS tenant_isolation ON public.inventory_items;
DROP POLICY IF EXISTS tenant_isolation ON public.inventory_categories;
DROP POLICY IF EXISTS tenant_isolation ON public.health_events;
DROP POLICY IF EXISTS tenant_isolation ON public.goods_receipts;
DROP POLICY IF EXISTS tenant_isolation ON public.goods_receipt_lines;
DROP POLICY IF EXISTS tenant_isolation ON public.fiscal_years;
DROP POLICY IF EXISTS tenant_isolation ON public.feed_issues;
DROP POLICY IF EXISTS tenant_isolation ON public.feed_consumption;
DROP POLICY IF EXISTS tenant_isolation ON public.farms;
DROP POLICY IF EXISTS tenant_isolation ON public.facilities;
DROP POLICY IF EXISTS tenant_isolation ON public.egg_transfer_requests;
DROP POLICY IF EXISTS tenant_isolation ON public.egg_sales;
DROP POLICY IF EXISTS tenant_isolation ON public.egg_sale_lines;
DROP POLICY IF EXISTS tenant_isolation ON public.egg_rejections;
DROP POLICY IF EXISTS tenant_isolation ON public.egg_grades;
DROP POLICY IF EXISTS tenant_isolation ON public.egg_collection_sessions;
DROP POLICY IF EXISTS tenant_isolation ON public.egg_collection_lines;
DROP POLICY IF EXISTS tenant_isolation ON public.document_sequences;
DROP POLICY IF EXISTS tenant_isolation ON public.customers;
DROP POLICY IF EXISTS tenant_isolation ON public.chart_of_accounts;
DROP POLICY IF EXISTS tenant_isolation ON public.batches;
DROP POLICY IF EXISTS tenant_isolation ON public.batch_transfers;
DROP POLICY IF EXISTS tenant_isolation ON public.batch_placements;
DROP POLICY IF EXISTS tenant_isolation ON public.bank_accounts;
DROP POLICY IF EXISTS tenant_isolation ON public.audit_logs;
DROP POLICY IF EXISTS tenant_isolation ON public.accounting_periods;
ALTER TABLE IF EXISTS ONLY public.veterinarian_visits DROP CONSTRAINT IF EXISTS veterinarian_visits_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.veterinarian_visits DROP CONSTRAINT IF EXISTS veterinarian_visits_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.veterinarian_visits DROP CONSTRAINT IF EXISTS veterinarian_visits_recorded_by_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccines DROP CONSTRAINT IF EXISTS vaccines_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_schedules DROP CONSTRAINT IF EXISTS vaccination_schedules_tenant_id_vaccine_id_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_schedules DROP CONSTRAINT IF EXISTS vaccination_schedules_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_schedules DROP CONSTRAINT IF EXISTS vaccination_schedules_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_schedules DROP CONSTRAINT IF EXISTS vaccination_schedules_created_by_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_records DROP CONSTRAINT IF EXISTS vaccination_records_tenant_id_vaccine_id_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_records DROP CONSTRAINT IF EXISTS vaccination_records_tenant_id_schedule_id_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_records DROP CONSTRAINT IF EXISTS vaccination_records_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_records DROP CONSTRAINT IF EXISTS vaccination_records_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_records DROP CONSTRAINT IF EXISTS vaccination_records_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_records DROP CONSTRAINT IF EXISTS vaccination_records_administered_by_fkey;
ALTER TABLE IF EXISTS ONLY public.user_roles DROP CONSTRAINT IF EXISTS user_roles_tenant_membership_id_fkey;
ALTER TABLE IF EXISTS ONLY public.user_roles DROP CONSTRAINT IF EXISTS user_roles_role_id_fkey;
ALTER TABLE IF EXISTS ONLY public.user_assignments DROP CONSTRAINT IF EXISTS user_assignments_tenant_membership_id_fkey;
ALTER TABLE IF EXISTS ONLY public.user_assignments DROP CONSTRAINT IF EXISTS user_assignments_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.units_of_measure DROP CONSTRAINT IF EXISTS units_of_measure_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.unit_conversions DROP CONSTRAINT IF EXISTS unit_conversions_tenant_id_to_unit_id_fkey;
ALTER TABLE IF EXISTS ONLY public.unit_conversions DROP CONSTRAINT IF EXISTS unit_conversions_tenant_id_from_unit_id_fkey;
ALTER TABLE IF EXISTS ONLY public.unit_conversions DROP CONSTRAINT IF EXISTS unit_conversions_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.tenant_memberships DROP CONSTRAINT IF EXISTS tenant_memberships_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.tenant_memberships DROP CONSTRAINT IF EXISTS tenant_memberships_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.tax_codes DROP CONSTRAINT IF EXISTS tax_codes_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.suppliers DROP CONSTRAINT IF EXISTS suppliers_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.stock_movements DROP CONSTRAINT IF EXISTS stock_movements_tenant_id_lot_id_fkey;
ALTER TABLE IF EXISTS ONLY public.stock_movements DROP CONSTRAINT IF EXISTS stock_movements_tenant_id_item_id_fkey;
ALTER TABLE IF EXISTS ONLY public.stock_movements DROP CONSTRAINT IF EXISTS stock_movements_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.stock_movements DROP CONSTRAINT IF EXISTS stock_movements_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.stock_movements DROP CONSTRAINT IF EXISTS stock_movements_actor_id_fkey;
ALTER TABLE IF EXISTS ONLY public.sessions DROP CONSTRAINT IF EXISTS sessions_user_id_fkey;
ALTER TABLE IF EXISTS ONLY public.sessions DROP CONSTRAINT IF EXISTS sessions_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.roles DROP CONSTRAINT IF EXISTS roles_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.role_permissions DROP CONSTRAINT IF EXISTS role_permissions_role_id_fkey;
ALTER TABLE IF EXISTS ONLY public.role_permissions DROP CONSTRAINT IF EXISTS role_permissions_permission_id_fkey;
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS purchase_orders_tenant_id_supplier_id_fkey;
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS purchase_orders_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS purchase_orders_created_by_fkey;
ALTER TABLE IF EXISTS ONLY public.purchase_order_lines DROP CONSTRAINT IF EXISTS purchase_order_lines_tenant_id_order_id_fkey;
ALTER TABLE IF EXISTS ONLY public.purchase_order_lines DROP CONSTRAINT IF EXISTS purchase_order_lines_tenant_id_item_id_fkey;
ALTER TABLE IF EXISTS ONLY public.purchase_order_lines DROP CONSTRAINT IF EXISTS purchase_order_lines_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_tenant_id_legal_entity_id_fkey;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_tenant_id_bank_account_id_fkey;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_created_by_fkey;
ALTER TABLE IF EXISTS ONLY public.owner_dashboard_snapshot DROP CONSTRAINT IF EXISTS owner_dashboard_snapshot_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.mortality_records DROP CONSTRAINT IF EXISTS mortality_records_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.mortality_records DROP CONSTRAINT IF EXISTS mortality_records_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.mortality_records DROP CONSTRAINT IF EXISTS mortality_records_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.mortality_records DROP CONSTRAINT IF EXISTS mortality_records_submitted_by_fkey;
ALTER TABLE IF EXISTS ONLY public.mortality_records DROP CONSTRAINT IF EXISTS mortality_records_reviewed_by_fkey;
ALTER TABLE IF EXISTS ONLY public.medicines DROP CONSTRAINT IF EXISTS medicines_tenant_id_inventory_item_id_fkey;
ALTER TABLE IF EXISTS ONLY public.medicines DROP CONSTRAINT IF EXISTS medicines_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.medicine_usage DROP CONSTRAINT IF EXISTS medicine_usage_tenant_id_medicine_id_fkey;
ALTER TABLE IF EXISTS ONLY public.medicine_usage DROP CONSTRAINT IF EXISTS medicine_usage_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.medicine_usage DROP CONSTRAINT IF EXISTS medicine_usage_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.medicine_usage DROP CONSTRAINT IF EXISTS medicine_usage_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.medicine_usage DROP CONSTRAINT IF EXISTS medicine_usage_administered_by_fkey;
ALTER TABLE IF EXISTS ONLY public.legal_entities DROP CONSTRAINT IF EXISTS legal_entities_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.journal_lines DROP CONSTRAINT IF EXISTS journal_lines_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.journal_lines DROP CONSTRAINT IF EXISTS journal_lines_tenant_id_entry_id_fkey;
ALTER TABLE IF EXISTS ONLY public.journal_lines DROP CONSTRAINT IF EXISTS journal_lines_tenant_id_account_id_fkey;
ALTER TABLE IF EXISTS ONLY public.journal_entries DROP CONSTRAINT IF EXISTS journal_entries_tenant_id_period_id_fkey;
ALTER TABLE IF EXISTS ONLY public.journal_entries DROP CONSTRAINT IF EXISTS journal_entries_tenant_id_legal_entity_id_fkey;
ALTER TABLE IF EXISTS ONLY public.journal_entries DROP CONSTRAINT IF EXISTS journal_entries_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.journal_entries DROP CONSTRAINT IF EXISTS journal_entries_posted_by_fkey;
ALTER TABLE IF EXISTS ONLY public.journal_entries DROP CONSTRAINT IF EXISTS journal_entries_created_by_fkey;
ALTER TABLE IF EXISTS ONLY public.inventory_lots DROP CONSTRAINT IF EXISTS inventory_lots_tenant_id_item_id_fkey;
ALTER TABLE IF EXISTS ONLY public.inventory_lots DROP CONSTRAINT IF EXISTS inventory_lots_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.inventory_lots DROP CONSTRAINT IF EXISTS inventory_lots_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.inventory_items DROP CONSTRAINT IF EXISTS inventory_items_tenant_id_unit_id_fkey;
ALTER TABLE IF EXISTS ONLY public.inventory_items DROP CONSTRAINT IF EXISTS inventory_items_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.inventory_items DROP CONSTRAINT IF EXISTS inventory_items_tenant_id_category_id_fkey;
ALTER TABLE IF EXISTS ONLY public.inventory_categories DROP CONSTRAINT IF EXISTS inventory_categories_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.health_events DROP CONSTRAINT IF EXISTS health_events_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.health_events DROP CONSTRAINT IF EXISTS health_events_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.health_events DROP CONSTRAINT IF EXISTS health_events_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.health_events DROP CONSTRAINT IF EXISTS health_events_recorded_by_fkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipts DROP CONSTRAINT IF EXISTS goods_receipts_tenant_id_supplier_id_fkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipts DROP CONSTRAINT IF EXISTS goods_receipts_tenant_id_order_id_fkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipts DROP CONSTRAINT IF EXISTS goods_receipts_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipts DROP CONSTRAINT IF EXISTS goods_receipts_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipts DROP CONSTRAINT IF EXISTS goods_receipts_received_by_fkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipt_lines DROP CONSTRAINT IF EXISTS goods_receipt_lines_tenant_id_receipt_id_fkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipt_lines DROP CONSTRAINT IF EXISTS goods_receipt_lines_tenant_id_lot_id_fkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipt_lines DROP CONSTRAINT IF EXISTS goods_receipt_lines_tenant_id_item_id_fkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipt_lines DROP CONSTRAINT IF EXISTS goods_receipt_lines_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.fiscal_years DROP CONSTRAINT IF EXISTS fiscal_years_tenant_id_legal_entity_id_fkey;
ALTER TABLE IF EXISTS ONLY public.fiscal_years DROP CONSTRAINT IF EXISTS fiscal_years_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_tenant_id_to_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_tenant_id_lot_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_tenant_id_item_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_tenant_id_from_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_issued_by_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_consumption DROP CONSTRAINT IF EXISTS feed_consumption_tenant_id_item_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_consumption DROP CONSTRAINT IF EXISTS feed_consumption_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_consumption DROP CONSTRAINT IF EXISTS feed_consumption_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_consumption DROP CONSTRAINT IF EXISTS feed_consumption_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.feed_consumption DROP CONSTRAINT IF EXISTS feed_consumption_recorded_by_fkey;
ALTER TABLE IF EXISTS ONLY public.farms DROP CONSTRAINT IF EXISTS farms_tenant_id_legal_entity_id_fkey;
ALTER TABLE IF EXISTS ONLY public.farms DROP CONSTRAINT IF EXISTS farms_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.facilities DROP CONSTRAINT IF EXISTS facilities_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.facilities DROP CONSTRAINT IF EXISTS facilities_tenant_id_farm_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_transfer_requests DROP CONSTRAINT IF EXISTS egg_transfer_requests_tenant_id_to_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_transfer_requests DROP CONSTRAINT IF EXISTS egg_transfer_requests_tenant_id_grade_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_transfer_requests DROP CONSTRAINT IF EXISTS egg_transfer_requests_tenant_id_from_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_transfer_requests DROP CONSTRAINT IF EXISTS egg_transfer_requests_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_transfer_requests DROP CONSTRAINT IF EXISTS egg_transfer_requests_requested_by_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_transfer_requests DROP CONSTRAINT IF EXISTS egg_transfer_requests_received_by_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_sales DROP CONSTRAINT IF EXISTS egg_sales_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_sales DROP CONSTRAINT IF EXISTS egg_sales_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_sales DROP CONSTRAINT IF EXISTS egg_sales_sold_by_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_sale_lines DROP CONSTRAINT IF EXISTS egg_sale_lines_tenant_id_sale_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_sale_lines DROP CONSTRAINT IF EXISTS egg_sale_lines_tenant_id_grade_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_sale_lines DROP CONSTRAINT IF EXISTS egg_sale_lines_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_rejections DROP CONSTRAINT IF EXISTS egg_rejections_tenant_id_session_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_rejections DROP CONSTRAINT IF EXISTS egg_rejections_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_grades DROP CONSTRAINT IF EXISTS egg_grades_tenant_id_inventory_item_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_grades DROP CONSTRAINT IF EXISTS egg_grades_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_collection_sessions DROP CONSTRAINT IF EXISTS egg_collection_sessions_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_collection_sessions DROP CONSTRAINT IF EXISTS egg_collection_sessions_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_collection_sessions DROP CONSTRAINT IF EXISTS egg_collection_sessions_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_collection_sessions DROP CONSTRAINT IF EXISTS egg_collection_sessions_collected_by_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_collection_lines DROP CONSTRAINT IF EXISTS egg_collection_lines_tenant_id_session_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_collection_lines DROP CONSTRAINT IF EXISTS egg_collection_lines_tenant_id_grade_id_fkey;
ALTER TABLE IF EXISTS ONLY public.egg_collection_lines DROP CONSTRAINT IF EXISTS egg_collection_lines_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.document_sequences DROP CONSTRAINT IF EXISTS document_sequences_tenant_id_legal_entity_id_fkey;
ALTER TABLE IF EXISTS ONLY public.document_sequences DROP CONSTRAINT IF EXISTS document_sequences_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.customers DROP CONSTRAINT IF EXISTS customers_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.chart_of_accounts DROP CONSTRAINT IF EXISTS chart_of_accounts_tenant_id_legal_entity_id_fkey;
ALTER TABLE IF EXISTS ONLY public.chart_of_accounts DROP CONSTRAINT IF EXISTS chart_of_accounts_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.batches DROP CONSTRAINT IF EXISTS batches_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_transfers DROP CONSTRAINT IF EXISTS batch_transfers_tenant_id_to_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_transfers DROP CONSTRAINT IF EXISTS batch_transfers_tenant_id_from_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_transfers DROP CONSTRAINT IF EXISTS batch_transfers_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_transfers DROP CONSTRAINT IF EXISTS batch_transfers_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_transfers DROP CONSTRAINT IF EXISTS batch_transfers_requested_by_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_transfers DROP CONSTRAINT IF EXISTS batch_transfers_received_by_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_placements DROP CONSTRAINT IF EXISTS batch_placements_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_placements DROP CONSTRAINT IF EXISTS batch_placements_tenant_id_facility_id_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_placements DROP CONSTRAINT IF EXISTS batch_placements_tenant_id_batch_id_fkey;
ALTER TABLE IF EXISTS ONLY public.batch_placements DROP CONSTRAINT IF EXISTS batch_placements_placed_by_fkey;
ALTER TABLE IF EXISTS ONLY public.bank_accounts DROP CONSTRAINT IF EXISTS bank_accounts_tenant_id_legal_entity_id_fkey;
ALTER TABLE IF EXISTS ONLY public.bank_accounts DROP CONSTRAINT IF EXISTS bank_accounts_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.bank_accounts DROP CONSTRAINT IF EXISTS bank_accounts_tenant_id_account_id_fkey;
ALTER TABLE IF EXISTS ONLY public.accounting_periods DROP CONSTRAINT IF EXISTS accounting_periods_tenant_id_fkey;
ALTER TABLE IF EXISTS ONLY public.accounting_periods DROP CONSTRAINT IF EXISTS accounting_periods_tenant_id_fiscal_year_id_fkey;
DROP INDEX IF EXISTS public.user_roles_role_id_idx;
DROP INDEX IF EXISTS public.user_assignments_membership_idx;
DROP INDEX IF EXISTS public.tenant_memberships_user_id_idx;
DROP INDEX IF EXISTS public.stock_movements_reference_idx;
DROP INDEX IF EXISTS public.stock_movements_lot_idx;
DROP INDEX IF EXISTS public.stock_movements_item_facility_idx;
DROP INDEX IF EXISTS public.sessions_user_id_idx;
DROP INDEX IF EXISTS public.mortality_status_idx;
DROP INDEX IF EXISTS public.mortality_facility_idx;
DROP INDEX IF EXISTS public.mortality_batch_idx;
DROP INDEX IF EXISTS public.legal_entities_tenant_id_idx;
DROP INDEX IF EXISTS public.journal_lines_entry_idx;
DROP INDEX IF EXISTS public.journal_lines_account_idx;
DROP INDEX IF EXISTS public.journal_entries_source_idx;
DROP INDEX IF EXISTS public.journal_entries_period_idx;
DROP INDEX IF EXISTS public.inventory_lots_item_facility_idx;
DROP INDEX IF EXISTS public.inventory_items_category_idx;
DROP INDEX IF EXISTS public.farms_tenant_id_idx;
DROP INDEX IF EXISTS public.facilities_tenant_farm_idx;
DROP INDEX IF EXISTS public.egg_transfer_to_idx;
DROP INDEX IF EXISTS public.egg_transfer_from_idx;
DROP INDEX IF EXISTS public.egg_sessions_facility_idx;
DROP INDEX IF EXISTS public.egg_sessions_batch_idx;
DROP INDEX IF EXISTS public.egg_sales_facility_idx;
DROP INDEX IF EXISTS public.egg_sale_lines_sale_idx;
DROP INDEX IF EXISTS public.egg_rejections_session_idx;
DROP INDEX IF EXISTS public.egg_lines_session_idx;
DROP INDEX IF EXISTS public.batch_transfers_to_idx;
DROP INDEX IF EXISTS public.batch_transfers_from_idx;
DROP INDEX IF EXISTS public.batch_transfers_batch_idx;
DROP INDEX IF EXISTS public.batch_placements_facility_idx;
DROP INDEX IF EXISTS public.batch_placements_batch_idx;
DROP INDEX IF EXISTS public.audit_logs_tenant_created_idx;
ALTER TABLE IF EXISTS ONLY public.veterinarian_visits DROP CONSTRAINT IF EXISTS veterinarian_visits_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.veterinarian_visits DROP CONSTRAINT IF EXISTS veterinarian_visits_pkey;
ALTER TABLE IF EXISTS ONLY public.vaccines DROP CONSTRAINT IF EXISTS vaccines_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.vaccines DROP CONSTRAINT IF EXISTS vaccines_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.vaccines DROP CONSTRAINT IF EXISTS vaccines_pkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_schedules DROP CONSTRAINT IF EXISTS vaccination_schedules_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.vaccination_schedules DROP CONSTRAINT IF EXISTS vaccination_schedules_pkey;
ALTER TABLE IF EXISTS ONLY public.vaccination_records DROP CONSTRAINT IF EXISTS vaccination_records_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.vaccination_records DROP CONSTRAINT IF EXISTS vaccination_records_pkey;
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS users_pkey;
ALTER TABLE IF EXISTS ONLY public.users DROP CONSTRAINT IF EXISTS users_email_key;
ALTER TABLE IF EXISTS ONLY public.user_roles DROP CONSTRAINT IF EXISTS user_roles_pkey;
ALTER TABLE IF EXISTS ONLY public.user_assignments DROP CONSTRAINT IF EXISTS user_assignments_pkey;
ALTER TABLE IF EXISTS ONLY public.units_of_measure DROP CONSTRAINT IF EXISTS units_of_measure_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.units_of_measure DROP CONSTRAINT IF EXISTS units_of_measure_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.units_of_measure DROP CONSTRAINT IF EXISTS units_of_measure_pkey;
ALTER TABLE IF EXISTS ONLY public.unit_conversions DROP CONSTRAINT IF EXISTS unit_conversions_tenant_id_from_unit_id_to_unit_id_key;
ALTER TABLE IF EXISTS ONLY public.unit_conversions DROP CONSTRAINT IF EXISTS unit_conversions_pkey;
ALTER TABLE IF EXISTS ONLY public.tenants DROP CONSTRAINT IF EXISTS tenants_pkey;
ALTER TABLE IF EXISTS ONLY public.tenant_memberships DROP CONSTRAINT IF EXISTS tenant_memberships_tenant_id_user_id_key;
ALTER TABLE IF EXISTS ONLY public.tenant_memberships DROP CONSTRAINT IF EXISTS tenant_memberships_pkey;
ALTER TABLE IF EXISTS ONLY public.tax_codes DROP CONSTRAINT IF EXISTS tax_codes_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.tax_codes DROP CONSTRAINT IF EXISTS tax_codes_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.tax_codes DROP CONSTRAINT IF EXISTS tax_codes_pkey;
ALTER TABLE IF EXISTS ONLY public.suppliers DROP CONSTRAINT IF EXISTS suppliers_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.suppliers DROP CONSTRAINT IF EXISTS suppliers_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.suppliers DROP CONSTRAINT IF EXISTS suppliers_pkey;
ALTER TABLE IF EXISTS ONLY public.stock_movements DROP CONSTRAINT IF EXISTS stock_movements_tenant_id_idempotency_key_key;
ALTER TABLE IF EXISTS ONLY public.stock_movements DROP CONSTRAINT IF EXISTS stock_movements_pkey;
ALTER TABLE IF EXISTS ONLY public.sessions DROP CONSTRAINT IF EXISTS sessions_token_hash_key;
ALTER TABLE IF EXISTS ONLY public.sessions DROP CONSTRAINT IF EXISTS sessions_pkey;
ALTER TABLE IF EXISTS ONLY public.roles DROP CONSTRAINT IF EXISTS roles_tenant_id_name_key;
ALTER TABLE IF EXISTS ONLY public.roles DROP CONSTRAINT IF EXISTS roles_pkey;
ALTER TABLE IF EXISTS ONLY public.role_permissions DROP CONSTRAINT IF EXISTS role_permissions_pkey;
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS purchase_orders_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS purchase_orders_pkey;
ALTER TABLE IF EXISTS ONLY public.purchase_order_lines DROP CONSTRAINT IF EXISTS purchase_order_lines_pkey;
ALTER TABLE IF EXISTS ONLY public.permissions DROP CONSTRAINT IF EXISTS permissions_pkey;
ALTER TABLE IF EXISTS ONLY public.permissions DROP CONSTRAINT IF EXISTS permissions_code_key;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_pkey;
ALTER TABLE IF EXISTS ONLY public.owner_dashboard_snapshot DROP CONSTRAINT IF EXISTS owner_dashboard_snapshot_pkey;
ALTER TABLE IF EXISTS ONLY public.mortality_records DROP CONSTRAINT IF EXISTS mortality_records_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.mortality_records DROP CONSTRAINT IF EXISTS mortality_records_pkey;
ALTER TABLE IF EXISTS ONLY public.medicines DROP CONSTRAINT IF EXISTS medicines_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.medicines DROP CONSTRAINT IF EXISTS medicines_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.medicines DROP CONSTRAINT IF EXISTS medicines_pkey;
ALTER TABLE IF EXISTS ONLY public.medicine_usage DROP CONSTRAINT IF EXISTS medicine_usage_tenant_id_idempotency_key_key;
ALTER TABLE IF EXISTS ONLY public.medicine_usage DROP CONSTRAINT IF EXISTS medicine_usage_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.medicine_usage DROP CONSTRAINT IF EXISTS medicine_usage_pkey;
ALTER TABLE IF EXISTS ONLY public.legal_entities DROP CONSTRAINT IF EXISTS legal_entities_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.legal_entities DROP CONSTRAINT IF EXISTS legal_entities_pkey;
ALTER TABLE IF EXISTS ONLY public.journal_lines DROP CONSTRAINT IF EXISTS journal_lines_pkey;
ALTER TABLE IF EXISTS ONLY public.journal_entries DROP CONSTRAINT IF EXISTS journal_entries_tenant_id_idempotency_key_key;
ALTER TABLE IF EXISTS ONLY public.journal_entries DROP CONSTRAINT IF EXISTS journal_entries_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.journal_entries DROP CONSTRAINT IF EXISTS journal_entries_pkey;
ALTER TABLE IF EXISTS ONLY public.inventory_lots DROP CONSTRAINT IF EXISTS inventory_lots_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.inventory_lots DROP CONSTRAINT IF EXISTS inventory_lots_pkey;
ALTER TABLE IF EXISTS ONLY public.inventory_items DROP CONSTRAINT IF EXISTS inventory_items_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.inventory_items DROP CONSTRAINT IF EXISTS inventory_items_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.inventory_items DROP CONSTRAINT IF EXISTS inventory_items_pkey;
ALTER TABLE IF EXISTS ONLY public.inventory_categories DROP CONSTRAINT IF EXISTS inventory_categories_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.inventory_categories DROP CONSTRAINT IF EXISTS inventory_categories_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.inventory_categories DROP CONSTRAINT IF EXISTS inventory_categories_pkey;
ALTER TABLE IF EXISTS ONLY public.health_events DROP CONSTRAINT IF EXISTS health_events_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.health_events DROP CONSTRAINT IF EXISTS health_events_pkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipts DROP CONSTRAINT IF EXISTS goods_receipts_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.goods_receipts DROP CONSTRAINT IF EXISTS goods_receipts_pkey;
ALTER TABLE IF EXISTS ONLY public.goods_receipt_lines DROP CONSTRAINT IF EXISTS goods_receipt_lines_pkey;
ALTER TABLE IF EXISTS ONLY public.fiscal_years DROP CONSTRAINT IF EXISTS fiscal_years_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.fiscal_years DROP CONSTRAINT IF EXISTS fiscal_years_pkey;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_tenant_id_idempotency_key_key;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.feed_issues DROP CONSTRAINT IF EXISTS feed_issues_pkey;
ALTER TABLE IF EXISTS ONLY public.feed_consumption DROP CONSTRAINT IF EXISTS feed_consumption_tenant_id_idempotency_key_key;
ALTER TABLE IF EXISTS ONLY public.feed_consumption DROP CONSTRAINT IF EXISTS feed_consumption_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.feed_consumption DROP CONSTRAINT IF EXISTS feed_consumption_pkey;
ALTER TABLE IF EXISTS ONLY public.farms DROP CONSTRAINT IF EXISTS farms_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.farms DROP CONSTRAINT IF EXISTS farms_pkey;
ALTER TABLE IF EXISTS ONLY public.facilities DROP CONSTRAINT IF EXISTS facilities_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.facilities DROP CONSTRAINT IF EXISTS facilities_pkey;
ALTER TABLE IF EXISTS ONLY public.egg_transfer_requests DROP CONSTRAINT IF EXISTS egg_transfer_requests_tenant_id_idempotency_key_key;
ALTER TABLE IF EXISTS ONLY public.egg_transfer_requests DROP CONSTRAINT IF EXISTS egg_transfer_requests_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.egg_transfer_requests DROP CONSTRAINT IF EXISTS egg_transfer_requests_pkey;
ALTER TABLE IF EXISTS ONLY public.egg_sales DROP CONSTRAINT IF EXISTS egg_sales_tenant_id_idempotency_key_key;
ALTER TABLE IF EXISTS ONLY public.egg_sales DROP CONSTRAINT IF EXISTS egg_sales_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.egg_sales DROP CONSTRAINT IF EXISTS egg_sales_pkey;
ALTER TABLE IF EXISTS ONLY public.egg_sale_lines DROP CONSTRAINT IF EXISTS egg_sale_lines_pkey;
ALTER TABLE IF EXISTS ONLY public.egg_rejections DROP CONSTRAINT IF EXISTS egg_rejections_pkey;
ALTER TABLE IF EXISTS ONLY public.egg_grades DROP CONSTRAINT IF EXISTS egg_grades_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.egg_grades DROP CONSTRAINT IF EXISTS egg_grades_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.egg_grades DROP CONSTRAINT IF EXISTS egg_grades_pkey;
ALTER TABLE IF EXISTS ONLY public.egg_collection_sessions DROP CONSTRAINT IF EXISTS egg_collection_sessions_tenant_id_idempotency_key_key;
ALTER TABLE IF EXISTS ONLY public.egg_collection_sessions DROP CONSTRAINT IF EXISTS egg_collection_sessions_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.egg_collection_sessions DROP CONSTRAINT IF EXISTS egg_collection_sessions_pkey;
ALTER TABLE IF EXISTS ONLY public.egg_collection_lines DROP CONSTRAINT IF EXISTS egg_collection_lines_pkey;
ALTER TABLE IF EXISTS ONLY public.document_sequences DROP CONSTRAINT IF EXISTS document_sequences_tenant_id_legal_entity_id_doc_type_key;
ALTER TABLE IF EXISTS ONLY public.document_sequences DROP CONSTRAINT IF EXISTS document_sequences_pkey;
ALTER TABLE IF EXISTS ONLY public.customers DROP CONSTRAINT IF EXISTS customers_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.customers DROP CONSTRAINT IF EXISTS customers_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.customers DROP CONSTRAINT IF EXISTS customers_pkey;
ALTER TABLE IF EXISTS ONLY public.chart_of_accounts DROP CONSTRAINT IF EXISTS chart_of_accounts_tenant_id_legal_entity_id_code_key;
ALTER TABLE IF EXISTS ONLY public.chart_of_accounts DROP CONSTRAINT IF EXISTS chart_of_accounts_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.chart_of_accounts DROP CONSTRAINT IF EXISTS chart_of_accounts_pkey;
ALTER TABLE IF EXISTS ONLY public.batches DROP CONSTRAINT IF EXISTS batches_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.batches DROP CONSTRAINT IF EXISTS batches_tenant_id_code_key;
ALTER TABLE IF EXISTS ONLY public.batches DROP CONSTRAINT IF EXISTS batches_pkey;
ALTER TABLE IF EXISTS ONLY public.batch_transfers DROP CONSTRAINT IF EXISTS batch_transfers_pkey;
ALTER TABLE IF EXISTS ONLY public.batch_placements DROP CONSTRAINT IF EXISTS batch_placements_pkey;
ALTER TABLE IF EXISTS ONLY public.bank_accounts DROP CONSTRAINT IF EXISTS bank_accounts_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.bank_accounts DROP CONSTRAINT IF EXISTS bank_accounts_pkey;
ALTER TABLE IF EXISTS ONLY public.audit_logs DROP CONSTRAINT IF EXISTS audit_logs_pkey;
ALTER TABLE IF EXISTS ONLY public.accounting_periods DROP CONSTRAINT IF EXISTS accounting_periods_tenant_id_id_key;
ALTER TABLE IF EXISTS ONLY public.accounting_periods DROP CONSTRAINT IF EXISTS accounting_periods_pkey;
DROP TABLE IF EXISTS public.veterinarian_visits;
DROP TABLE IF EXISTS public.vaccines;
DROP TABLE IF EXISTS public.vaccination_schedules;
DROP TABLE IF EXISTS public.vaccination_records;
DROP TABLE IF EXISTS public.users;
DROP TABLE IF EXISTS public.user_roles;
DROP TABLE IF EXISTS public.user_assignments;
DROP TABLE IF EXISTS public.units_of_measure;
DROP TABLE IF EXISTS public.unit_conversions;
DROP TABLE IF EXISTS public.tenants;
DROP TABLE IF EXISTS public.tenant_memberships;
DROP TABLE IF EXISTS public.tax_codes;
DROP TABLE IF EXISTS public.suppliers;
DROP TABLE IF EXISTS public.stock_movements;
DROP TABLE IF EXISTS public.sessions;
DROP TABLE IF EXISTS public.roles;
DROP TABLE IF EXISTS public.role_permissions;
DROP TABLE IF EXISTS public.purchase_orders;
DROP TABLE IF EXISTS public.purchase_order_lines;
DROP TABLE IF EXISTS public.permissions;
DROP TABLE IF EXISTS public.payments;
DROP TABLE IF EXISTS public.owner_dashboard_snapshot;
DROP TABLE IF EXISTS public.mortality_records;
DROP TABLE IF EXISTS public.medicines;
DROP TABLE IF EXISTS public.medicine_usage;
DROP TABLE IF EXISTS public.legal_entities;
DROP TABLE IF EXISTS public.journal_lines;
DROP TABLE IF EXISTS public.journal_entries;
DROP TABLE IF EXISTS public.inventory_lots;
DROP TABLE IF EXISTS public.inventory_items;
DROP TABLE IF EXISTS public.inventory_categories;
DROP TABLE IF EXISTS public.health_events;
DROP TABLE IF EXISTS public.goods_receipts;
DROP TABLE IF EXISTS public.goods_receipt_lines;
DROP TABLE IF EXISTS public.fiscal_years;
DROP TABLE IF EXISTS public.feed_issues;
DROP TABLE IF EXISTS public.feed_consumption;
DROP TABLE IF EXISTS public.farms;
DROP TABLE IF EXISTS public.facilities;
DROP TABLE IF EXISTS public.egg_transfer_requests;
DROP TABLE IF EXISTS public.egg_sales;
DROP TABLE IF EXISTS public.egg_sale_lines;
DROP TABLE IF EXISTS public.egg_rejections;
DROP TABLE IF EXISTS public.egg_grades;
DROP TABLE IF EXISTS public.egg_collection_sessions;
DROP TABLE IF EXISTS public.egg_collection_lines;
DROP TABLE IF EXISTS public.document_sequences;
DROP TABLE IF EXISTS public.customers;
DROP TABLE IF EXISTS public.chart_of_accounts;
DROP TABLE IF EXISTS public.batches;
DROP TABLE IF EXISTS public.batch_transfers;
DROP TABLE IF EXISTS public.batch_placements;
DROP TABLE IF EXISTS public.bank_accounts;
DROP TABLE IF EXISTS public.audit_logs;
DROP TABLE IF EXISTS public.accounting_periods;
DROP EXTENSION IF EXISTS citext;
--
-- Name: citext; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS citext WITH SCHEMA public;


--
-- Name: EXTENSION citext; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION citext IS 'data type for case-insensitive character strings';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: accounting_periods; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.accounting_periods (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    fiscal_year_id uuid NOT NULL,
    name text NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    is_closed boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT accounting_periods_check CHECK ((end_date > start_date))
);


ALTER TABLE public.accounting_periods OWNER TO farmops;

--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.audit_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid,
    user_id uuid,
    event text NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.audit_logs OWNER TO farmops;

--
-- Name: bank_accounts; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.bank_accounts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    legal_entity_id uuid NOT NULL,
    name text NOT NULL,
    account_number text,
    bank_name text,
    account_id uuid,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.bank_accounts OWNER TO farmops;

--
-- Name: batch_placements; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.batch_placements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    batch_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    quantity bigint NOT NULL,
    placed_at timestamp with time zone DEFAULT now() NOT NULL,
    placed_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT batch_placements_quantity_check CHECK ((quantity > 0))
);


ALTER TABLE public.batch_placements OWNER TO farmops;

--
-- Name: batch_transfers; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.batch_transfers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    batch_id uuid NOT NULL,
    from_facility_id uuid NOT NULL,
    to_facility_id uuid NOT NULL,
    quantity bigint NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    requested_by uuid NOT NULL,
    requested_at timestamp with time zone DEFAULT now() NOT NULL,
    received_by uuid,
    received_at timestamp with time zone,
    CONSTRAINT batch_transfers_check CHECK ((from_facility_id <> to_facility_id)),
    CONSTRAINT batch_transfers_check1 CHECK (((status = 'received'::text) = ((received_by IS NOT NULL) AND (received_at IS NOT NULL)))),
    CONSTRAINT batch_transfers_quantity_check CHECK ((quantity > 0)),
    CONSTRAINT batch_transfers_status_check CHECK ((status = ANY (ARRAY['requested'::text, 'received'::text, 'cancelled'::text])))
);


ALTER TABLE public.batch_transfers OWNER TO farmops;

--
-- Name: batches; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.batches (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    code text NOT NULL,
    source_type text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    closed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT batches_check CHECK (((status = 'closed'::text) = (closed_at IS NOT NULL))),
    CONSTRAINT batches_source_type_check CHECK ((source_type = ANY (ARRAY['external_supplier'::text, 'own_rearing'::text]))),
    CONSTRAINT batches_status_check CHECK ((status = ANY (ARRAY['active'::text, 'closed'::text])))
);


ALTER TABLE public.batches OWNER TO farmops;

--
-- Name: chart_of_accounts; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.chart_of_accounts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    legal_entity_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    account_type text NOT NULL,
    parent_id uuid,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT chart_of_accounts_account_type_check CHECK ((account_type = ANY (ARRAY['asset'::text, 'liability'::text, 'equity'::text, 'income'::text, 'expense'::text, 'cogs'::text])))
);


ALTER TABLE public.chart_of_accounts OWNER TO farmops;

--
-- Name: customers; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.customers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    contact text,
    address text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.customers OWNER TO farmops;

--
-- Name: document_sequences; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.document_sequences (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    legal_entity_id uuid NOT NULL,
    doc_type text NOT NULL,
    prefix text DEFAULT ''::text NOT NULL,
    next_number bigint DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.document_sequences OWNER TO farmops;

--
-- Name: egg_collection_lines; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.egg_collection_lines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    session_id uuid NOT NULL,
    grade_id uuid NOT NULL,
    quantity bigint NOT NULL,
    weight_grams numeric,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT egg_collection_lines_quantity_check CHECK ((quantity > 0))
);


ALTER TABLE public.egg_collection_lines OWNER TO farmops;

--
-- Name: egg_collection_sessions; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.egg_collection_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    batch_id uuid NOT NULL,
    collected_at timestamp with time zone DEFAULT now() NOT NULL,
    collected_by uuid NOT NULL,
    notes text,
    idempotency_key text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.egg_collection_sessions OWNER TO farmops;

--
-- Name: egg_grades; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.egg_grades (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    inventory_item_id uuid NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.egg_grades OWNER TO farmops;

--
-- Name: egg_rejections; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.egg_rejections (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    session_id uuid NOT NULL,
    quantity bigint NOT NULL,
    reason text DEFAULT 'damaged'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT egg_rejections_quantity_check CHECK ((quantity > 0))
);


ALTER TABLE public.egg_rejections OWNER TO farmops;

--
-- Name: egg_sale_lines; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.egg_sale_lines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    sale_id uuid NOT NULL,
    grade_id uuid NOT NULL,
    quantity bigint NOT NULL,
    unit_price numeric NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT egg_sale_lines_quantity_check CHECK ((quantity > 0)),
    CONSTRAINT egg_sale_lines_unit_price_check CHECK ((unit_price >= (0)::numeric))
);


ALTER TABLE public.egg_sale_lines OWNER TO farmops;

--
-- Name: egg_sales; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.egg_sales (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    sold_at timestamp with time zone DEFAULT now() NOT NULL,
    sold_by uuid NOT NULL,
    customer_name text,
    notes text,
    idempotency_key text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.egg_sales OWNER TO farmops;

--
-- Name: egg_transfer_requests; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.egg_transfer_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    from_facility_id uuid NOT NULL,
    to_facility_id uuid NOT NULL,
    grade_id uuid NOT NULL,
    quantity bigint NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    requested_by uuid NOT NULL,
    requested_at timestamp with time zone DEFAULT now() NOT NULL,
    received_by uuid,
    received_at timestamp with time zone,
    idempotency_key text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT egg_transfer_requests_check CHECK ((from_facility_id <> to_facility_id)),
    CONSTRAINT egg_transfer_requests_check1 CHECK (((status = 'received'::text) = ((received_by IS NOT NULL) AND (received_at IS NOT NULL)))),
    CONSTRAINT egg_transfer_requests_quantity_check CHECK ((quantity > 0)),
    CONSTRAINT egg_transfer_requests_status_check CHECK ((status = ANY (ARRAY['requested'::text, 'received'::text, 'cancelled'::text])))
);


ALTER TABLE public.egg_transfer_requests OWNER TO farmops;

--
-- Name: facilities; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.facilities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    farm_id uuid NOT NULL,
    facility_type text NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT facilities_facility_type_check CHECK ((facility_type = ANY (ARRAY['layer_shed'::text, 'brooder_shed'::text, 'rearing_shed'::text, 'hatchery'::text, 'godown'::text, 'other'::text])))
);


ALTER TABLE public.facilities OWNER TO farmops;

--
-- Name: farms; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.farms (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    legal_entity_id uuid,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.farms OWNER TO farmops;

--
-- Name: feed_consumption; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.feed_consumption (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    batch_id uuid,
    item_id uuid NOT NULL,
    quantity bigint NOT NULL,
    consumed_at date DEFAULT CURRENT_DATE NOT NULL,
    recorded_by uuid NOT NULL,
    notes text,
    idempotency_key text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT feed_consumption_quantity_check CHECK ((quantity > 0))
);


ALTER TABLE public.feed_consumption OWNER TO farmops;

--
-- Name: feed_issues; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.feed_issues (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    from_facility_id uuid NOT NULL,
    to_facility_id uuid NOT NULL,
    batch_id uuid,
    item_id uuid NOT NULL,
    lot_id uuid,
    quantity bigint NOT NULL,
    issued_by uuid NOT NULL,
    issued_at timestamp with time zone DEFAULT now() NOT NULL,
    notes text,
    idempotency_key text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT feed_issues_check CHECK ((from_facility_id <> to_facility_id)),
    CONSTRAINT feed_issues_quantity_check CHECK ((quantity > 0))
);


ALTER TABLE public.feed_issues OWNER TO farmops;

--
-- Name: fiscal_years; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.fiscal_years (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    legal_entity_id uuid NOT NULL,
    name text NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    is_closed boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT fiscal_years_check CHECK ((end_date > start_date))
);


ALTER TABLE public.fiscal_years OWNER TO farmops;

--
-- Name: goods_receipt_lines; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.goods_receipt_lines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    receipt_id uuid NOT NULL,
    item_id uuid NOT NULL,
    lot_id uuid,
    quantity bigint NOT NULL,
    unit_cost numeric NOT NULL,
    expiry_date date,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT goods_receipt_lines_quantity_check CHECK ((quantity > 0)),
    CONSTRAINT goods_receipt_lines_unit_cost_check CHECK ((unit_cost >= (0)::numeric))
);


ALTER TABLE public.goods_receipt_lines OWNER TO farmops;

--
-- Name: goods_receipts; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.goods_receipts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    order_id uuid,
    supplier_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    receipt_date date DEFAULT CURRENT_DATE NOT NULL,
    received_by uuid NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.goods_receipts OWNER TO farmops;

--
-- Name: health_events; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.health_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    batch_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    event_type text NOT NULL,
    event_date date DEFAULT CURRENT_DATE NOT NULL,
    description text,
    recorded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.health_events OWNER TO farmops;

--
-- Name: inventory_categories; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.inventory_categories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.inventory_categories OWNER TO farmops;

--
-- Name: inventory_items; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.inventory_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    category_id uuid NOT NULL,
    unit_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.inventory_items OWNER TO farmops;

--
-- Name: inventory_lots; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.inventory_lots (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    item_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    lot_code text,
    unit_cost numeric DEFAULT 0 NOT NULL,
    expiry_date date,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT inventory_lots_unit_cost_check CHECK ((unit_cost >= (0)::numeric))
);


ALTER TABLE public.inventory_lots OWNER TO farmops;

--
-- Name: journal_entries; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.journal_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    legal_entity_id uuid NOT NULL,
    period_id uuid NOT NULL,
    entry_date date NOT NULL,
    description text NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    source_type text,
    source_id uuid,
    idempotency_key text,
    posted_by uuid,
    posted_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT journal_entries_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'posted'::text, 'reversed'::text])))
);


ALTER TABLE public.journal_entries OWNER TO farmops;

--
-- Name: journal_lines; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.journal_lines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    entry_id uuid NOT NULL,
    account_id uuid NOT NULL,
    description text,
    debit numeric DEFAULT 0 NOT NULL,
    credit numeric DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT journal_lines_check CHECK (((debit > (0)::numeric) OR (credit > (0)::numeric))),
    CONSTRAINT journal_lines_check1 CHECK ((NOT ((debit > (0)::numeric) AND (credit > (0)::numeric)))),
    CONSTRAINT journal_lines_credit_check CHECK ((credit >= (0)::numeric)),
    CONSTRAINT journal_lines_debit_check CHECK ((debit >= (0)::numeric))
);


ALTER TABLE public.journal_lines OWNER TO farmops;

--
-- Name: legal_entities; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.legal_entities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.legal_entities OWNER TO farmops;

--
-- Name: medicine_usage; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.medicine_usage (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    medicine_id uuid NOT NULL,
    batch_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    quantity bigint NOT NULL,
    used_at date DEFAULT CURRENT_DATE NOT NULL,
    administered_by uuid NOT NULL,
    notes text,
    idempotency_key text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT medicine_usage_quantity_check CHECK ((quantity > 0))
);


ALTER TABLE public.medicine_usage OWNER TO farmops;

--
-- Name: medicines; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.medicines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    inventory_item_id uuid NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.medicines OWNER TO farmops;

--
-- Name: mortality_records; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.mortality_records (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    batch_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    quantity bigint NOT NULL,
    cause text,
    recorded_date date DEFAULT CURRENT_DATE NOT NULL,
    submitted_by uuid NOT NULL,
    submitted_at timestamp with time zone DEFAULT now() NOT NULL,
    status text DEFAULT 'submitted'::text NOT NULL,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    review_reason text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mortality_records_check CHECK (((status = 'submitted'::text) = ((reviewed_by IS NULL) AND (reviewed_at IS NULL)))),
    CONSTRAINT mortality_records_quantity_check CHECK ((quantity > 0)),
    CONSTRAINT mortality_records_status_check CHECK ((status = ANY (ARRAY['submitted'::text, 'approved'::text, 'rejected'::text])))
);


ALTER TABLE public.mortality_records OWNER TO farmops;

--
-- Name: owner_dashboard_snapshot; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.owner_dashboard_snapshot (
    tenant_id uuid NOT NULL,
    live_bird_count bigint NOT NULL,
    hen_day_production_pct numeric(5,2) NOT NULL,
    eggs_collected_mtd bigint NOT NULL,
    egg_revenue_mtd numeric(14,2) NOT NULL,
    feed_cost_mtd numeric(14,2) NOT NULL,
    mortality_rate_pct numeric(5,2) NOT NULL,
    net_margin_pct numeric(5,2) NOT NULL,
    pending_approvals_count integer NOT NULL,
    snapshot_date date NOT NULL
);


ALTER TABLE public.owner_dashboard_snapshot OWNER TO farmops;

--
-- Name: payments; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.payments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    legal_entity_id uuid NOT NULL,
    payment_type text NOT NULL,
    amount numeric NOT NULL,
    payment_date date DEFAULT CURRENT_DATE NOT NULL,
    bank_account_id uuid,
    reference text,
    notes text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT payments_amount_check CHECK ((amount > (0)::numeric)),
    CONSTRAINT payments_payment_type_check CHECK ((payment_type = ANY (ARRAY['received'::text, 'made'::text])))
);


ALTER TABLE public.payments OWNER TO farmops;

--
-- Name: permissions; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.permissions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL
);


ALTER TABLE public.permissions OWNER TO farmops;

--
-- Name: purchase_order_lines; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.purchase_order_lines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    order_id uuid NOT NULL,
    item_id uuid NOT NULL,
    quantity bigint NOT NULL,
    unit_cost numeric NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT purchase_order_lines_quantity_check CHECK ((quantity > 0)),
    CONSTRAINT purchase_order_lines_unit_cost_check CHECK ((unit_cost >= (0)::numeric))
);


ALTER TABLE public.purchase_order_lines OWNER TO farmops;

--
-- Name: purchase_orders; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.purchase_orders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    supplier_id uuid NOT NULL,
    order_date date DEFAULT CURRENT_DATE NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    notes text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT purchase_orders_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'submitted'::text, 'received'::text, 'cancelled'::text])))
);


ALTER TABLE public.purchase_orders OWNER TO farmops;

--
-- Name: role_permissions; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.role_permissions (
    role_id uuid NOT NULL,
    permission_id uuid NOT NULL
);


ALTER TABLE public.role_permissions OWNER TO farmops;

--
-- Name: roles; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.roles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL
);


ALTER TABLE public.roles OWNER TO farmops;

--
-- Name: sessions; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    token_hash text NOT NULL,
    csrf_token text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked_at timestamp with time zone
);


ALTER TABLE public.sessions OWNER TO farmops;

--
-- Name: stock_movements; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.stock_movements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    item_id uuid NOT NULL,
    lot_id uuid,
    facility_id uuid NOT NULL,
    quantity bigint NOT NULL,
    reference_type text NOT NULL,
    reference_id uuid NOT NULL,
    idempotency_key text NOT NULL,
    actor_id uuid NOT NULL,
    movement_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT stock_movements_quantity_check CHECK ((quantity <> 0))
);


ALTER TABLE public.stock_movements OWNER TO farmops;

--
-- Name: suppliers; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.suppliers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    contact text,
    address text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.suppliers OWNER TO farmops;

--
-- Name: tax_codes; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.tax_codes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    rate numeric NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT tax_codes_rate_check CHECK ((rate >= (0)::numeric))
);


ALTER TABLE public.tax_codes OWNER TO farmops;

--
-- Name: tenant_memberships; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.tenant_memberships (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.tenant_memberships OWNER TO farmops;

--
-- Name: tenants; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.tenants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.tenants OWNER TO farmops;

--
-- Name: unit_conversions; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.unit_conversions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    from_unit_id uuid NOT NULL,
    to_unit_id uuid NOT NULL,
    factor numeric NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT unit_conversions_check CHECK ((from_unit_id <> to_unit_id)),
    CONSTRAINT unit_conversions_factor_check CHECK ((factor > (0)::numeric))
);


ALTER TABLE public.unit_conversions OWNER TO farmops;

--
-- Name: units_of_measure; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.units_of_measure (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.units_of_measure OWNER TO farmops;

--
-- Name: user_assignments; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.user_assignments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    tenant_membership_id uuid NOT NULL,
    scope_type text NOT NULL,
    scope_id text NOT NULL
);


ALTER TABLE public.user_assignments OWNER TO farmops;

--
-- Name: user_roles; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.user_roles (
    tenant_membership_id uuid NOT NULL,
    role_id uuid NOT NULL
);


ALTER TABLE public.user_roles OWNER TO farmops;

--
-- Name: users; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email public.citext NOT NULL,
    password_hash text NOT NULL,
    display_name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.users OWNER TO farmops;

--
-- Name: vaccination_records; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.vaccination_records (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    schedule_id uuid,
    vaccine_id uuid NOT NULL,
    batch_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    vaccinated_at date DEFAULT CURRENT_DATE NOT NULL,
    birds_vaccinated bigint NOT NULL,
    administered_by uuid NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT vaccination_records_birds_vaccinated_check CHECK ((birds_vaccinated > 0))
);


ALTER TABLE public.vaccination_records OWNER TO farmops;

--
-- Name: vaccination_schedules; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.vaccination_schedules (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    vaccine_id uuid NOT NULL,
    batch_id uuid NOT NULL,
    scheduled_date date NOT NULL,
    age_days integer,
    notes text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.vaccination_schedules OWNER TO farmops;

--
-- Name: vaccines; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.vaccines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.vaccines OWNER TO farmops;

--
-- Name: veterinarian_visits; Type: TABLE; Schema: public; Owner: farmops
--

CREATE TABLE public.veterinarian_visits (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    facility_id uuid NOT NULL,
    visit_date date DEFAULT CURRENT_DATE NOT NULL,
    veterinarian text NOT NULL,
    purpose text,
    findings text,
    recorded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.veterinarian_visits OWNER TO farmops;

--
-- Data for Name: accounting_periods; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.accounting_periods (id, tenant_id, fiscal_year_id, name, start_date, end_date, is_closed, created_at) FROM stdin;
b2000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	b1000000-0000-0000-0000-000000000001	Dec 2026	2026-12-01	2026-12-31	f	2026-12-11 10:00:19.229428+00
b2000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	b1000000-0000-0000-0000-000000000001	Nov 2026	2026-11-01	2026-11-30	f	2026-12-11 10:50:48.554199+00
\.


--
-- Data for Name: audit_logs; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.audit_logs (id, tenant_id, user_id, event, metadata, created_at) FROM stdin;
f2d760c6-47fa-4a7a-ba9b-43eb0857990d	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 10:01:13.302905+00
a46d76cd-e83a-4963-a14f-e72db517db6e	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 10:07:47.971877+00
e596bc75-70c8-4be1-95a7-aed515d7713c	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	feed.issued	{"item_id": "cc000000-0000-0000-0000-000000000010", "issue_id": "bc72599a-1848-41e9-a3d7-0756bb3f2e14", "quantity": 10}	2026-12-11 10:07:47.998341+00
c3f30bc8-ea0f-4b1c-8441-0f0d566f16b3	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	accounting.journal_created	{"entry_id": "662be31a-6480-4064-ad0b-6d75f955a18c"}	2026-12-11 10:08:09.678578+00
4a3e04b7-67f6-4c09-a140-ab7866927289	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	accounting.journal_posted	{"entry_id": "662be31a-6480-4064-ad0b-6d75f955a18c"}	2026-12-11 10:08:09.710918+00
ad976769-cd23-4900-9e36-8f546bc84129	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000002	auth.login_success	{}	2026-12-11 10:08:36.928734+00
6db05ea8-3d91-4e29-b623-b5ef8a137978	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000003	auth.login_success	{}	2026-12-11 10:08:36.983063+00
a3a5a76d-e88d-441e-ab62-10340b2b57c1	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000004	auth.login_success	{}	2026-12-11 10:08:37.014918+00
6ce35d66-1c6f-4d44-a11e-12c593053784	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 10:09:11.047055+00
f339c76b-fe18-4011-8fa5-5ae76ede958e	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000002	auth.login_success	{}	2026-12-11 10:09:14.904736+00
a38556f7-8dbb-4ecc-aac2-c8f1569f7d84	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000002	mortality.approved	{"record_id": "a7000000-0000-0000-0000-000000000001"}	2026-12-11 10:09:16.03704+00
1857fb6f-8e50-442b-953a-fa2d205b87b8	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000004	auth.login_success	{}	2026-12-11 10:09:18.177152+00
b86c3796-8a1c-4cbc-9675-8eea5cda927b	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000004	auth.login_success	{}	2026-12-11 10:10:05.837557+00
27f26346-c972-4447-817f-52772268f5a4	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000004	auth.login_success	{}	2026-12-11 10:11:51.871066+00
9c6eac80-94ea-4b11-a3c3-d9e86355df88	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 10:12:01.828325+00
6e5884e3-4a7a-4e08-8e58-0cdbe202e32c	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000002	auth.login_success	{}	2026-12-11 10:12:05.589913+00
7a53d8eb-5a03-4726-b51b-f2e38f1fa0e3	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000004	auth.login_success	{}	2026-12-11 10:12:08.238458+00
b93fa807-b0b2-4e1c-9d5e-14dbaf881446	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000004	mortality.submitted	{"batch_id": "88888888-8888-8888-8888-000000000001", "quantity": 3, "record_id": "ccf01ea1-2d7a-41cc-814f-e25d950ae20a", "facility_id": "66666666-6666-6666-6666-000000000001"}	2026-12-11 10:12:09.617452+00
444d1eff-02e1-4f13-9ce7-6863c594189a	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 10:34:47.314229+00
570529ba-de24-430f-99e3-ff3d7c247df6	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 12:02:52.247117+00
7fba0d97-712f-4932-b36a-f0759341a8e8	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 12:14:35.69377+00
162dc486-079a-478a-bb92-8dac0cc05272	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 12:43:19.605779+00
24bb05bd-4675-41b6-aa71-7d6388058248	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 12:46:27.449698+00
eef46e27-7be3-41e7-8b79-ac04f261cc5d	\N	33333333-3333-3333-3333-000000000001	auth.login_failure	{"reason": "bad_password", "email_sha256": "6d8bf5bb60316de001938b5fd78ffed8eee46423c2494d3372e1b142869dcccb"}	2026-12-11 16:15:22.252028+00
95e7b92c-e7d7-4b98-9dbc-4846f8b157e4	\N	33333333-3333-3333-3333-000000000001	auth.login_failure	{"reason": "bad_password", "email_sha256": "6d8bf5bb60316de001938b5fd78ffed8eee46423c2494d3372e1b142869dcccb"}	2026-12-11 16:16:17.476607+00
614ab9a8-87ea-436d-85ab-3221fc64105a	\N	33333333-3333-3333-3333-000000000001	auth.login_failure	{"reason": "bad_password", "email_sha256": "6d8bf5bb60316de001938b5fd78ffed8eee46423c2494d3372e1b142869dcccb"}	2026-12-11 16:16:28.041686+00
613564a5-bd7d-4b18-8da6-523a14b6a0a2	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	auth.login_success	{}	2026-12-11 16:17:48.631439+00
69b6ad7f-9433-4401-9493-4a035d202d1d	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	farms.facility_created	{"farm_id": "55555555-5555-5555-5555-000000000001", "facility_id": "0bae1fc5-e7c8-4852-95dc-6ed105716f8b", "facility_type": "rearing_shed"}	2026-12-11 16:19:00.214629+00
7b9fb767-c473-4df2-b813-639b4235f193	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	farms.facility_created	{"farm_id": "55555555-5555-5555-5555-000000000002", "facility_id": "75b455c6-6a2f-40e2-a855-eed0c442f890", "facility_type": "godown"}	2026-12-11 16:19:11.744263+00
d5ebeb16-4c16-4f27-83cb-202b57fc199b	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	farms.facility_created	{"farm_id": "55555555-5555-5555-5555-000000000002", "facility_id": "411a4954-e6d6-4728-be75-2f7e09ea53a2", "facility_type": "rearing_shed"}	2026-12-11 16:19:18.920332+00
9b77bbc0-8528-47a1-9e36-e863dd8194f0	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	mortality.submitted	{"batch_id": "88888888-8888-8888-8888-000000000003", "quantity": 6676, "record_id": "945a8520-4220-46fc-9d1e-cfcbd024873a", "facility_id": "66666666-6666-6666-6666-000000000001"}	2026-12-11 16:20:15.262655+00
12063c40-167e-445a-9108-6b83abf876ea	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	mortality.submitted	{"batch_id": "88888888-8888-8888-8888-000000000003", "quantity": 6676, "record_id": "e992b90c-af5d-4980-a829-30a31fb5e8b5", "facility_id": "66666666-6666-6666-6666-000000000001"}	2026-12-11 16:20:16.969935+00
\.


--
-- Data for Name: bank_accounts; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.bank_accounts (id, tenant_id, legal_entity_id, name, account_number, bank_name, account_id, is_active, created_at) FROM stdin;
\.


--
-- Data for Name: batch_placements; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.batch_placements (id, tenant_id, batch_id, facility_id, quantity, placed_at, placed_by, created_at) FROM stdin;
99999999-9999-9999-9999-000000000001	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000001	66666666-6666-6666-6666-000000000001	12000	2026-09-01 06:00:00+00	33333333-3333-3333-3333-000000000003	2026-12-11 10:00:19.21412+00
99999999-9999-9999-9999-000000000002	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000002	66666666-6666-6666-6666-000000000002	15000	2026-09-01 06:00:00+00	33333333-3333-3333-3333-000000000003	2026-12-11 10:50:48.513128+00
99999999-9999-9999-9999-000000000003	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000003	66666666-6666-6666-6666-000000000004	19400	2026-07-20 06:00:00+00	33333333-3333-3333-3333-000000000003	2026-12-11 10:50:48.513128+00
\.


--
-- Data for Name: batch_transfers; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.batch_transfers (id, tenant_id, batch_id, from_facility_id, to_facility_id, quantity, status, requested_by, requested_at, received_by, received_at) FROM stdin;
\.


--
-- Data for Name: batches; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.batches (id, tenant_id, code, source_type, status, closed_at, created_at) FROM stdin;
88888888-8888-8888-8888-000000000001	11111111-1111-1111-1111-111111111111	Batch R3-04	own_rearing	active	\N	2026-12-11 10:00:19.213424+00
88888888-8888-8888-8888-000000000002	11111111-1111-1111-1111-111111111111	Batch PL-02	external_supplier	active	\N	2026-12-11 10:50:48.512008+00
88888888-8888-8888-8888-000000000003	11111111-1111-1111-1111-111111111111	Batch PL-03	own_rearing	active	\N	2026-12-11 10:50:48.512008+00
\.


--
-- Data for Name: chart_of_accounts; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.chart_of_accounts (id, tenant_id, legal_entity_id, code, name, account_type, parent_id, is_active, created_at) FROM stdin;
b3000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	1000	Cash	asset	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	1100	Bank Account	asset	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	1200	Accounts Receivable	asset	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	1300	Egg Inventory	asset	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	1400	Feed Inventory	asset	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	2000	Accounts Payable	liability	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000007	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	3000	Owner Equity	equity	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000008	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	4000	Egg Sales Revenue	income	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000009	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	5000	Feed Cost	cogs	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000010	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	5100	Medicine Cost	expense	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000011	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	5200	Labour & Operations	expense	\N	t	2026-12-11 10:00:19.229807+00
b3000000-0000-0000-0000-000000000012	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	5300	Transport & Logistics	expense	\N	t	2026-12-11 10:50:48.555948+00
b3000000-0000-0000-0000-000000000013	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	5400	Utilities & Maintenance	expense	\N	t	2026-12-11 10:50:48.555948+00
\.


--
-- Data for Name: customers; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.customers (id, tenant_id, code, name, contact, address, is_active, created_at) FROM stdin;
\.


--
-- Data for Name: document_sequences; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.document_sequences (id, tenant_id, legal_entity_id, doc_type, prefix, next_number, created_at) FROM stdin;
\.


--
-- Data for Name: egg_collection_lines; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.egg_collection_lines (id, tenant_id, session_id, grade_id, quantity, weight_grams, created_at) FROM stdin;
ef000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000001	dd000000-0000-0000-0000-000000000001	3200	\N	2026-12-11 10:00:19.219273+00
ef000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000001	dd000000-0000-0000-0000-000000000002	800	\N	2026-12-11 10:00:19.219273+00
ef000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000001	dd000000-0000-0000-0000-000000000003	200	\N	2026-12-11 10:00:19.219273+00
ef000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000002	dd000000-0000-0000-0000-000000000001	2900	\N	2026-12-11 10:00:19.219273+00
ef000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000002	dd000000-0000-0000-0000-000000000002	600	\N	2026-12-11 10:00:19.219273+00
ef000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000003	dd000000-0000-0000-0000-000000000001	3400	\N	2026-12-11 10:00:19.219273+00
ef000000-0000-0000-0000-000000000007	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000003	dd000000-0000-0000-0000-000000000002	750	\N	2026-12-11 10:00:19.219273+00
ef000000-0000-0000-0000-000000000008	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000003	dd000000-0000-0000-0000-000000000003	180	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000009	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000004	dd000000-0000-0000-0000-000000000001	3200	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000010	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000004	dd000000-0000-0000-0000-000000000002	680	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000011	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000005	dd000000-0000-0000-0000-000000000001	3600	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000012	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000005	dd000000-0000-0000-0000-000000000002	920	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000013	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000006	dd000000-0000-0000-0000-000000000001	3450	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000014	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000006	dd000000-0000-0000-0000-000000000002	870	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000015	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000007	dd000000-0000-0000-0000-000000000001	3550	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000016	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000007	dd000000-0000-0000-0000-000000000002	910	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000017	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000008	dd000000-0000-0000-0000-000000000001	3380	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000018	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000008	dd000000-0000-0000-0000-000000000002	840	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000019	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000009	dd000000-0000-0000-0000-000000000001	3620	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000020	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000009	dd000000-0000-0000-0000-000000000002	950	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000021	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000010	dd000000-0000-0000-0000-000000000001	3500	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000022	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000010	dd000000-0000-0000-0000-000000000002	880	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000023	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000011	dd000000-0000-0000-0000-000000000001	3150	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000024	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000011	dd000000-0000-0000-0000-000000000002	710	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000025	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000012	dd000000-0000-0000-0000-000000000001	3480	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000026	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000012	dd000000-0000-0000-0000-000000000002	860	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000027	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000013	dd000000-0000-0000-0000-000000000001	3520	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000028	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000013	dd000000-0000-0000-0000-000000000002	890	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000029	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000014	dd000000-0000-0000-0000-000000000001	3200	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000030	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000014	dd000000-0000-0000-0000-000000000002	730	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000040	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000020	dd000000-0000-0000-0000-000000000001	2800	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000041	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000020	dd000000-0000-0000-0000-000000000002	650	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000042	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000021	dd000000-0000-0000-0000-000000000001	2750	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000043	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000021	dd000000-0000-0000-0000-000000000002	620	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000044	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000022	dd000000-0000-0000-0000-000000000001	2900	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000045	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000022	dd000000-0000-0000-0000-000000000002	680	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000046	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000023	dd000000-0000-0000-0000-000000000001	2850	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000047	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000023	dd000000-0000-0000-0000-000000000002	640	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000048	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000024	dd000000-0000-0000-0000-000000000001	2920	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000049	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000024	dd000000-0000-0000-0000-000000000002	690	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000050	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000025	dd000000-0000-0000-0000-000000000001	2780	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000051	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000025	dd000000-0000-0000-0000-000000000002	630	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000052	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000026	dd000000-0000-0000-0000-000000000001	2870	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000053	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000026	dd000000-0000-0000-0000-000000000002	660	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000054	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000027	dd000000-0000-0000-0000-000000000001	2830	\N	2026-12-11 10:50:48.521599+00
ef000000-0000-0000-0000-000000000055	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000027	dd000000-0000-0000-0000-000000000002	670	\N	2026-12-11 10:50:48.521599+00
\.


--
-- Data for Name: egg_collection_sessions; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.egg_collection_sessions (id, tenant_id, facility_id, batch_id, collected_at, collected_by, notes, idempotency_key, created_at) FROM stdin;
ee000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-08 07:00:00+00	33333333-3333-3333-3333-000000000004	Morning collection	\N	2026-12-11 10:00:19.218458+00
ee000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-08 15:00:00+00	33333333-3333-3333-3333-000000000004	Afternoon collection	\N	2026-12-11 10:00:19.218458+00
ee000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-09 07:00:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:00:19.218458+00
ee000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-02 15:00:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-03 07:00:00+00	33333333-3333-3333-3333-000000000004	Morning collection	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-04 07:00:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000007	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-05 07:00:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000008	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-06 07:00:00+00	33333333-3333-3333-3333-000000000004	Morning collection	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000009	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-07 07:00:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000010	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-08 07:00:00+00	33333333-3333-3333-3333-000000000004	Morning collection	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000011	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-08 15:00:00+00	33333333-3333-3333-3333-000000000004	Afternoon collection	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000012	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-09 07:00:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000013	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-10 07:00:00+00	33333333-3333-3333-3333-000000000004	Morning collection	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000014	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	88888888-8888-8888-8888-000000000001	2026-12-10 15:00:00+00	33333333-3333-3333-3333-000000000004	Afternoon collection	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000020	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000002	88888888-8888-8888-8888-000000000002	2026-12-03 07:30:00+00	33333333-3333-3333-3333-000000000004	Shed B morning	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000021	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000002	88888888-8888-8888-8888-000000000002	2026-12-04 07:30:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000022	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000002	88888888-8888-8888-8888-000000000002	2026-12-05 07:30:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000023	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000002	88888888-8888-8888-8888-000000000002	2026-12-06 07:30:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000024	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000002	88888888-8888-8888-8888-000000000002	2026-12-07 07:30:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000025	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000002	88888888-8888-8888-8888-000000000002	2026-12-08 07:30:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000026	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000002	88888888-8888-8888-8888-000000000002	2026-12-09 07:30:00+00	33333333-3333-3333-3333-000000000004	\N	\N	2026-12-11 10:50:48.517847+00
ee000000-0000-0000-0000-000000000027	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000002	88888888-8888-8888-8888-000000000002	2026-12-10 07:30:00+00	33333333-3333-3333-3333-000000000004	Shed B morning	\N	2026-12-11 10:50:48.517847+00
\.


--
-- Data for Name: egg_grades; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.egg_grades (id, tenant_id, code, name, inventory_item_id, sort_order, is_active, created_at) FROM stdin;
dd000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	A	Grade A	cc000000-0000-0000-0000-000000000001	1	t	2026-12-11 10:00:19.217841+00
dd000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	B	Grade B	cc000000-0000-0000-0000-000000000002	2	t	2026-12-11 10:00:19.217841+00
dd000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	C	Grade C	cc000000-0000-0000-0000-000000000003	3	t	2026-12-11 10:00:19.217841+00
\.


--
-- Data for Name: egg_rejections; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.egg_rejections (id, tenant_id, session_id, quantity, reason, created_at) FROM stdin;
f0000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000001	45	cracked	2026-12-11 10:00:19.219959+00
f0000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000003	30	thin shell	2026-12-11 10:00:19.219959+00
f0000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000006	42	cracked	2026-12-11 10:50:48.524694+00
f0000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000010	35	dirty	2026-12-11 10:50:48.524694+00
f0000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000020	28	cracked	2026-12-11 10:50:48.524694+00
f0000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	ee000000-0000-0000-0000-000000000025	31	thin shell	2026-12-11 10:50:48.524694+00
\.


--
-- Data for Name: egg_sale_lines; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.egg_sale_lines (id, tenant_id, sale_id, grade_id, quantity, unit_price, created_at) FROM stdin;
f5000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	f4000000-0000-0000-0000-000000000001	dd000000-0000-0000-0000-000000000001	500	5.50	2026-12-11 10:00:19.223007+00
f5000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	f4000000-0000-0000-0000-000000000001	dd000000-0000-0000-0000-000000000002	500	4.80	2026-12-11 10:50:48.534298+00
f5000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	f4000000-0000-0000-0000-000000000002	dd000000-0000-0000-0000-000000000001	1500	5.60	2026-12-11 10:50:48.534298+00
f5000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	f4000000-0000-0000-0000-000000000003	dd000000-0000-0000-0000-000000000001	1000	5.50	2026-12-11 10:50:48.534298+00
f5000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	f4000000-0000-0000-0000-000000000003	dd000000-0000-0000-0000-000000000002	800	4.75	2026-12-11 10:50:48.534298+00
f5000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	f4000000-0000-0000-0000-000000000004	dd000000-0000-0000-0000-000000000001	1200	5.55	2026-12-11 10:50:48.534298+00
f5000000-0000-0000-0000-000000000007	11111111-1111-1111-1111-111111111111	f4000000-0000-0000-0000-000000000004	dd000000-0000-0000-0000-000000000002	600	4.80	2026-12-11 10:50:48.534298+00
f5000000-0000-0000-0000-000000000008	11111111-1111-1111-1111-111111111111	f4000000-0000-0000-0000-000000000005	dd000000-0000-0000-0000-000000000001	1800	5.60	2026-12-11 10:50:48.534298+00
f5000000-0000-0000-0000-000000000009	11111111-1111-1111-1111-111111111111	f4000000-0000-0000-0000-000000000005	dd000000-0000-0000-0000-000000000002	400	4.90	2026-12-11 10:50:48.534298+00
\.


--
-- Data for Name: egg_sales; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.egg_sales (id, tenant_id, facility_id, sold_at, sold_by, customer_name, notes, idempotency_key, created_at) FROM stdin;
f4000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000003	2026-12-10 09:00:00+00	33333333-3333-3333-3333-000000000001	Sharma Traders	First sale from godown	\N	2026-12-11 10:00:19.222055+00
f4000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000003	2026-12-07 10:00:00+00	33333333-3333-3333-3333-000000000001	Desai Eggs Wholesale	\N	\N	2026-12-11 10:50:48.532615+00
f4000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000003	2026-12-08 11:00:00+00	33333333-3333-3333-3333-000000000001	Mehta Retail	Weekly supply	\N	2026-12-11 10:50:48.532615+00
f4000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000003	2026-12-09 09:30:00+00	33333333-3333-3333-3333-000000000001	Joshi Hotels	\N	\N	2026-12-11 10:50:48.532615+00
f4000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000003	2026-12-10 10:00:00+00	33333333-3333-3333-3333-000000000001	Shah Traders	Repeat order	\N	2026-12-11 10:50:48.532615+00
\.


--
-- Data for Name: egg_transfer_requests; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.egg_transfer_requests (id, tenant_id, from_facility_id, to_facility_id, grade_id, quantity, status, requested_by, requested_at, received_by, received_at, idempotency_key, created_at) FROM stdin;
f2000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	66666666-6666-6666-6666-000000000003	dd000000-0000-0000-0000-000000000001	2000	received	33333333-3333-3333-3333-000000000003	2026-12-09 10:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-09 11:00:00+00	\N	2026-12-11 10:00:19.221238+00
f2000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000001	66666666-6666-6666-6666-000000000003	dd000000-0000-0000-0000-000000000001	2500	requested	33333333-3333-3333-3333-000000000003	2026-12-10 16:00:00+00	\N	\N	\N	2026-12-11 10:51:02.860214+00
\.


--
-- Data for Name: facilities; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.facilities (id, tenant_id, farm_id, facility_type, name, created_at) FROM stdin;
66666666-6666-6666-6666-000000000001	11111111-1111-1111-1111-111111111111	55555555-5555-5555-5555-000000000001	layer_shed	Shed A	2026-12-11 10:00:19.211713+00
66666666-6666-6666-6666-000000000002	11111111-1111-1111-1111-111111111111	55555555-5555-5555-5555-000000000002	layer_shed	Shed B	2026-12-11 10:00:19.211713+00
66666666-6666-6666-6666-000000000004	11111111-1111-1111-1111-111111111111	55555555-5555-5555-5555-000000000001	layer_shed	Shed C	2026-12-11 10:50:48.508808+00
66666666-6666-6666-6666-000000000003	11111111-1111-1111-1111-111111111111	55555555-5555-5555-5555-000000000001	godown	Patel Main Godown	2026-12-11 10:00:19.216148+00
0bae1fc5-e7c8-4852-95dc-6ed105716f8b	11111111-1111-1111-1111-111111111111	55555555-5555-5555-5555-000000000001	rearing_shed	test	2026-12-11 16:19:00.214629+00
75b455c6-6a2f-40e2-a855-eed0c442f890	11111111-1111-1111-1111-111111111111	55555555-5555-5555-5555-000000000002	godown	hhhghgh	2026-12-11 16:19:11.744263+00
411a4954-e6d6-4728-be75-2f7e09ea53a2	11111111-1111-1111-1111-111111111111	55555555-5555-5555-5555-000000000002	rearing_shed	gfdfdgf	2026-12-11 16:19:18.920332+00
\.


--
-- Data for Name: farms; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.farms (id, tenant_id, legal_entity_id, name, created_at) FROM stdin;
55555555-5555-5555-5555-000000000001	11111111-1111-1111-1111-111111111111	\N	Patel Layer Farm	2026-12-11 10:00:19.211089+00
55555555-5555-5555-5555-000000000002	11111111-1111-1111-1111-111111111111	\N	Patel Rearing Unit	2026-12-11 10:00:19.211089+00
\.


--
-- Data for Name: feed_consumption; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.feed_consumption (id, tenant_id, facility_id, batch_id, item_id, quantity, consumed_at, recorded_by, notes, idempotency_key, created_at) FROM stdin;
\.


--
-- Data for Name: feed_issues; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.feed_issues (id, tenant_id, from_facility_id, to_facility_id, batch_id, item_id, lot_id, quantity, issued_by, issued_at, notes, idempotency_key, created_at) FROM stdin;
bc72599a-1848-41e9-a3d7-0756bb3f2e14	11111111-1111-1111-1111-111111111111	66666666-6666-6666-6666-000000000003	66666666-6666-6666-6666-000000000001	\N	cc000000-0000-0000-0000-000000000010	\N	10	33333333-3333-3333-3333-000000000001	2026-12-11 10:07:47.998341+00	\N	\N	2026-12-11 10:07:47.998341+00
\.


--
-- Data for Name: fiscal_years; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.fiscal_years (id, tenant_id, legal_entity_id, name, start_date, end_date, is_closed, created_at) FROM stdin;
b1000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	FY 2026-27	2026-04-01	2027-03-31	f	2026-12-11 10:00:19.229043+00
\.


--
-- Data for Name: goods_receipt_lines; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.goods_receipt_lines (id, tenant_id, receipt_id, item_id, lot_id, quantity, unit_cost, expiry_date, created_at) FROM stdin;
a5100000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	a5000000-0000-0000-0000-000000000001	cc000000-0000-0000-0000-000000000010	a4000000-0000-0000-0000-000000000001	500	32.50	2027-06-30	2026-12-11 10:00:19.227002+00
a5100000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	a5000000-0000-0000-0000-000000000002	cc000000-0000-0000-0000-000000000010	a4000000-0000-0000-0000-000000000002	600	33.00	2027-07-15	2026-12-11 10:50:48.548052+00
a5100000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	a5000000-0000-0000-0000-000000000003	cc000000-0000-0000-0000-000000000011	a4000000-0000-0000-0000-000000000003	400	28.75	2027-05-30	2026-12-11 10:50:48.548052+00
\.


--
-- Data for Name: goods_receipts; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.goods_receipts (id, tenant_id, order_id, supplier_id, facility_id, receipt_date, received_by, notes, created_at) FROM stdin;
a5000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	\N	a1000000-0000-0000-0000-000000000001	66666666-6666-6666-6666-000000000003	2026-12-11	33333333-3333-3333-3333-000000000001	\N	2026-12-11 10:00:19.226509+00
a5000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	\N	a1000000-0000-0000-0000-000000000001	66666666-6666-6666-6666-000000000003	2026-12-11	33333333-3333-3333-3333-000000000001	\N	2026-12-11 10:50:48.545493+00
a5000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	\N	a1000000-0000-0000-0000-000000000002	66666666-6666-6666-6666-000000000003	2026-12-11	33333333-3333-3333-3333-000000000001	\N	2026-12-11 10:50:48.545493+00
\.


--
-- Data for Name: health_events; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.health_events (id, tenant_id, batch_id, facility_id, event_type, event_date, description, recorded_by, created_at) FROM stdin;
\.


--
-- Data for Name: inventory_categories; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.inventory_categories (id, tenant_id, code, name, created_at) FROM stdin;
bb000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	eggs	Eggs	2026-12-11 10:00:19.216838+00
bb000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	feed	Feed	2026-12-11 10:00:19.216838+00
bb000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	medicine	Medicine	2026-12-11 10:00:19.216838+00
\.


--
-- Data for Name: inventory_items; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.inventory_items (id, tenant_id, category_id, unit_id, code, name, is_active, created_at) FROM stdin;
cc000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	bb000000-0000-0000-0000-000000000001	aa000000-0000-0000-0000-000000000001	egg_grade_a	Eggs — Grade A	t	2026-12-11 10:00:19.21724+00
cc000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	bb000000-0000-0000-0000-000000000001	aa000000-0000-0000-0000-000000000001	egg_grade_b	Eggs — Grade B	t	2026-12-11 10:00:19.21724+00
cc000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	bb000000-0000-0000-0000-000000000001	aa000000-0000-0000-0000-000000000001	egg_grade_c	Eggs — Grade C	t	2026-12-11 10:00:19.21724+00
cc000000-0000-0000-0000-000000000010	11111111-1111-1111-1111-111111111111	bb000000-0000-0000-0000-000000000002	aa000000-0000-0000-0000-000000000002	layer_feed	Layer Feed (Standard)	t	2026-12-11 10:00:19.224422+00
cc000000-0000-0000-0000-000000000011	11111111-1111-1111-1111-111111111111	bb000000-0000-0000-0000-000000000002	aa000000-0000-0000-0000-000000000002	grower_feed	Grower Feed	t	2026-12-11 10:00:19.224422+00
cc000000-0000-0000-0000-000000000020	11111111-1111-1111-1111-111111111111	bb000000-0000-0000-0000-000000000003	aa000000-0000-0000-0000-000000000003	med_antibiotic	Antibiotic (Enrofloxacin)	t	2026-12-11 10:00:19.224422+00
cc000000-0000-0000-0000-000000000012	11111111-1111-1111-1111-111111111111	bb000000-0000-0000-0000-000000000002	aa000000-0000-0000-0000-000000000002	pre_layer_feed	Pre-Layer Feed	t	2026-12-11 10:50:48.538696+00
cc000000-0000-0000-0000-000000000021	11111111-1111-1111-1111-111111111111	bb000000-0000-0000-0000-000000000003	aa000000-0000-0000-0000-000000000003	med_vitamin	Vitamin Supplement	t	2026-12-11 10:50:48.538696+00
\.


--
-- Data for Name: inventory_lots; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.inventory_lots (id, tenant_id, item_id, facility_id, lot_code, unit_cost, expiry_date, created_at) FROM stdin;
a4000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000010	66666666-6666-6666-6666-000000000003	\N	32.50	2027-06-30	2026-12-11 10:00:19.22546+00
a4000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000010	66666666-6666-6666-6666-000000000003	\N	33.00	2027-07-15	2026-12-11 10:50:48.54413+00
a4000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000011	66666666-6666-6666-6666-000000000003	\N	28.75	2027-05-30	2026-12-11 10:50:48.54413+00
\.


--
-- Data for Name: journal_entries; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.journal_entries (id, tenant_id, legal_entity_id, period_id, entry_date, description, status, source_type, source_id, idempotency_key, posted_by, posted_at, created_by, created_at) FROM stdin;
b4000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-10	Egg sale to Sharma Traders	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-10 12:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:00:19.231033+00
662be31a-6480-4064-ad0b-6d75f955a18c	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-11	Scale-balance test	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-11 10:08:09.713855+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:08:09.678578+00
b4000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-07	Egg sale to Desai Eggs Wholesale	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-07 14:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-08	Egg sale to Mehta Retail	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-08 13:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-09	Egg sale to Joshi Hotels	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-09 12:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-10	Egg sale to Shah Traders (repeat)	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-10 12:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-03	Feed purchase — Patel Feed Mills (800kg layer)	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-03 15:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000007	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-06	Feed purchase — Patel Feed Mills (600kg layer)	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-06 16:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000008	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-08	Feed purchase — Gujarat Agro (400kg grower)	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-08 16:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000009	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-05	Labour wages — first week Dec	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-05 17:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000010	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-07	Transport charges — egg delivery	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-07 18:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000011	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-09	Electricity bill — sheds	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-09 17:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
b4000000-0000-0000-0000-000000000012	11111111-1111-1111-1111-111111111111	b0000000-0000-0000-0000-000000000001	b2000000-0000-0000-0000-000000000001	2026-12-10	Medicine purchase — Enrofloxacin	posted	\N	\N	\N	33333333-3333-3333-3333-000000000001	2026-12-10 16:00:00+00	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.557097+00
\.


--
-- Data for Name: journal_lines; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.journal_lines (id, tenant_id, entry_id, account_id, description, debit, credit, created_at) FROM stdin;
b5000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000001	b3000000-0000-0000-0000-000000000003	AR - Sharma Traders	2750	0	2026-12-11 10:00:19.231591+00
b5000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000001	b3000000-0000-0000-0000-000000000008	Egg sales	0	2750	2026-12-11 10:00:19.231591+00
dd653986-dd5f-48a6-bd1e-c86987ab14a5	11111111-1111-1111-1111-111111111111	662be31a-6480-4064-ad0b-6d75f955a18c	b3000000-0000-0000-0000-000000000001	\N	100	0	2026-12-11 10:08:09.678578+00
a15266b1-a934-4bd6-ab48-e5e399e5d986	11111111-1111-1111-1111-111111111111	662be31a-6480-4064-ad0b-6d75f955a18c	b3000000-0000-0000-0000-000000000007	\N	0	100.00	2026-12-11 10:08:09.678578+00
b5000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000002	b3000000-0000-0000-0000-000000000003	AR - Desai Eggs	8400	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000002	b3000000-0000-0000-0000-000000000008	Egg sales	0	8400	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000003	b3000000-0000-0000-0000-000000000003	AR - Mehta Retail	9300	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000003	b3000000-0000-0000-0000-000000000008	Egg sales	0	9300	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000007	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000004	b3000000-0000-0000-0000-000000000003	AR - Joshi Hotels	9540	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000008	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000004	b3000000-0000-0000-0000-000000000008	Egg sales	0	9540	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000009	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000005	b3000000-0000-0000-0000-000000000003	AR - Shah Traders	12040	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000010	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000005	b3000000-0000-0000-0000-000000000008	Egg sales	0	12040	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000011	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000006	b3000000-0000-0000-0000-000000000005	Feed inventory in	26000	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000012	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000006	b3000000-0000-0000-0000-000000000006	AP - Patel Feed Mills	0	26000	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000013	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000007	b3000000-0000-0000-0000-000000000005	Feed inventory in	19800	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000014	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000007	b3000000-0000-0000-0000-000000000006	AP - Patel Feed Mills	0	19800	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000015	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000008	b3000000-0000-0000-0000-000000000005	Feed inventory in	11500	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000016	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000008	b3000000-0000-0000-0000-000000000006	AP - Gujarat Agro	0	11500	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000017	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000009	b3000000-0000-0000-0000-000000000011	Labour wages	45000	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000018	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000009	b3000000-0000-0000-0000-000000000001	Cash payment	0	45000	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000019	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000010	b3000000-0000-0000-0000-000000000012	Transport charges	8500	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000020	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000010	b3000000-0000-0000-0000-000000000001	Cash payment	0	8500	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000021	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000011	b3000000-0000-0000-0000-000000000013	Electricity bill	12000	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000022	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000011	b3000000-0000-0000-0000-000000000002	Bank payment	0	12000	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000023	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000012	b3000000-0000-0000-0000-000000000010	Enrofloxacin purchase	3200	0	2026-12-11 10:50:48.558892+00
b5000000-0000-0000-0000-000000000024	11111111-1111-1111-1111-111111111111	b4000000-0000-0000-0000-000000000012	b3000000-0000-0000-0000-000000000001	Cash payment	0	3200	2026-12-11 10:50:48.558892+00
\.


--
-- Data for Name: legal_entities; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.legal_entities (id, tenant_id, name, created_at) FROM stdin;
b0000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	Patel Poultry Pvt Ltd	2026-12-11 10:00:19.228733+00
\.


--
-- Data for Name: medicine_usage; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.medicine_usage (id, tenant_id, medicine_id, batch_id, facility_id, quantity, used_at, administered_by, notes, idempotency_key, created_at) FROM stdin;
\.


--
-- Data for Name: medicines; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.medicines (id, tenant_id, code, name, inventory_item_id, is_active, created_at) FROM stdin;
a2000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	MED-001	Enrofloxacin	cc000000-0000-0000-0000-000000000020	t	2026-12-11 10:00:19.224682+00
a2000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	MED-002	Vitamin Supplement	cc000000-0000-0000-0000-000000000021	t	2026-12-11 10:50:48.540431+00
\.


--
-- Data for Name: mortality_records; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.mortality_records (id, tenant_id, batch_id, facility_id, quantity, cause, recorded_date, submitted_by, submitted_at, status, reviewed_by, reviewed_at, review_reason, created_at) FROM stdin;
a7000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000001	66666666-6666-6666-6666-000000000001	8	unknown	2026-12-11	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.228198+00	approved	33333333-3333-3333-3333-000000000003	2026-12-09 14:00:00+00	\N	2026-12-11 10:00:19.228198+00
a7000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000001	66666666-6666-6666-6666-000000000001	15	heat stress	2026-12-11	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.227638+00	approved	33333333-3333-3333-3333-000000000002	2026-12-11 10:09:16.039109+00	\N	2026-12-11 10:00:19.227638+00
ccf01ea1-2d7a-41cc-814f-e25d950ae20a	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000001	66666666-6666-6666-6666-000000000001	3	\N	2026-12-11	33333333-3333-3333-3333-000000000004	2026-12-11 10:12:09.617452+00	submitted	\N	\N	\N	2026-12-11 10:12:09.617452+00
a7000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000002	66666666-6666-6666-6666-000000000002	6	unknown	2026-12-11	33333333-3333-3333-3333-000000000004	2026-12-11 10:50:48.550074+00	submitted	\N	\N	\N	2026-12-11 10:50:48.550074+00
a7000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000001	66666666-6666-6666-6666-000000000001	12	respiratory	2026-12-11	33333333-3333-3333-3333-000000000004	2026-12-11 10:50:48.55067+00	approved	33333333-3333-3333-3333-000000000003	2026-12-07 10:00:00+00	\N	2026-12-11 10:50:48.55067+00
a7000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000002	66666666-6666-6666-6666-000000000002	5	predator	2026-12-11	33333333-3333-3333-3333-000000000004	2026-12-11 10:50:48.55067+00	approved	33333333-3333-3333-3333-000000000003	2026-12-08 09:00:00+00	\N	2026-12-11 10:50:48.55067+00
a7000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000003	66666666-6666-6666-6666-000000000004	10	heat stress	2026-12-11	33333333-3333-3333-3333-000000000004	2026-12-11 10:50:48.55067+00	approved	33333333-3333-3333-3333-000000000003	2026-12-09 11:00:00+00	\N	2026-12-11 10:50:48.55067+00
945a8520-4220-46fc-9d1e-cfcbd024873a	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000003	66666666-6666-6666-6666-000000000001	6676	yygtygyy	2026-12-11	33333333-3333-3333-3333-000000000001	2026-12-11 16:20:15.262655+00	submitted	\N	\N	\N	2026-12-11 16:20:15.262655+00
e992b90c-af5d-4980-a829-30a31fb5e8b5	11111111-1111-1111-1111-111111111111	88888888-8888-8888-8888-000000000003	66666666-6666-6666-6666-000000000001	6676	yygtygyy	2026-12-11	33333333-3333-3333-3333-000000000001	2026-12-11 16:20:16.969935+00	submitted	\N	\N	\N	2026-12-11 16:20:16.969935+00
\.


--
-- Data for Name: owner_dashboard_snapshot; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.owner_dashboard_snapshot (tenant_id, live_bird_count, hen_day_production_pct, eggs_collected_mtd, egg_revenue_mtd, feed_cost_mtd, mortality_rate_pct, net_margin_pct, pending_approvals_count, snapshot_date) FROM stdin;
11111111-1111-1111-1111-111111111111	52400	89.60	1580000	4960000.00	2140000.00	0.38	31.20	5	2026-12-11
\.


--
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.payments (id, tenant_id, legal_entity_id, payment_type, amount, payment_date, bank_account_id, reference, notes, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: permissions; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.permissions (id, code) FROM stdin;
503cfb8e-3aa7-41c6-b647-9dd544b6d704	dashboard.view_owner_summary
8aa6ee76-5dce-49f5-8f2e-154c9a90e538	farms.view
82c81996-166e-4892-8d47-a7b187e121b2	farms.create
3ba53d5f-64b2-46ed-bb6a-5ba8a663e3c1	farms.update
3b2be31e-8b31-498c-8bde-9a0587688049	facilities.view
e2ca3b50-0252-4b8b-a55a-95098bd956cc	facilities.create
05c9bb12-f2c6-4bf7-ab3e-7bfa3c0c80b3	facilities.assign
4e1f77a1-6a9c-49a0-adf6-cc52c469ee18	batches.view
c6d2b046-ea1d-4c6b-a108-c4383fa2423a	batches.create
9b07dd13-5801-4066-b66d-1c064eac2635	batches.transfer
5d407fc9-681c-4c5a-bac3-deb36bcd9170	batches.close
f267fb23-81ea-4692-8616-b7d400db2f07	eggs.view
c9867c98-0ff1-4bb4-aa3a-aa81901c3fcf	eggs.collect
8349f323-67d4-4f42-a13b-feacf1c16e48	eggs.grade
add5c620-6c43-44ad-9f32-cd3baa86d4e7	eggs.transfer
73fb5451-c1b0-49d1-8ae9-dbd840dbc48a	eggs.approve
2b078f15-0266-4377-b9da-152d18bcbc5c	eggs.sell
4384d10f-083b-47b9-bd50-9125159f4555	inventory.view
a9644723-4eb4-4616-aab0-3796e2b442ce	inventory.transfer
5518f0fe-6275-4a24-a464-2b66102e3f84	inventory.adjust
bc20c8b2-12fa-4e8d-a40f-0314151f10a0	feed.view
8dac7ecc-d635-4737-ad01-ae47c8eed9c6	feed.receive
58eafe80-df97-4b24-86f4-fefddaec281c	feed.issue
9f8414d6-15a4-42ee-a4d8-c13e321d079c	feed.consume
8eaff0d0-7350-4680-9455-5f2e9817b8bb	feed.adjust
2d4cc9cb-a435-4e55-add7-2b2f3126ff09	health.view
3150e44d-af3b-4d29-8248-bb6d4c65afb8	vaccination.schedule
8691b165-5200-4f53-8e43-56b662ce0066	vaccination.record
4899dc7a-b9fe-4d83-bf36-f0d387a9c21a	mortality.record
b0180953-f448-414d-ad85-da241337d645	mortality.approve
3e8eefd9-b190-4b3f-9ea4-9513c6a99a44	accounting.view
6d2fef74-662d-4394-9aef-8e5d9b672656	accounting.post
b75a01ec-168d-4b45-b3e5-ac34889e3d38	accounting.reverse
ce4d5fc7-4d69-4b6d-830d-ca5319294c3f	accounting.close_period
eed74f72-b2e7-4f98-8053-44ceb2ce5b2c	reports.view
ef5c4e86-a1c2-4f7f-8036-d5a4912db95e	users.manage
5964796f-37dd-46e1-a037-bc24a5d7bc1e	roles.manage
\.


--
-- Data for Name: purchase_order_lines; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.purchase_order_lines (id, tenant_id, order_id, item_id, quantity, unit_cost, created_at) FROM stdin;
\.


--
-- Data for Name: purchase_orders; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.purchase_orders (id, tenant_id, supplier_id, order_date, status, notes, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: role_permissions; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.role_permissions (role_id, permission_id) FROM stdin;
22222222-2222-2222-2222-000000000001	503cfb8e-3aa7-41c6-b647-9dd544b6d704
22222222-2222-2222-2222-000000000002	8aa6ee76-5dce-49f5-8f2e-154c9a90e538
22222222-2222-2222-2222-000000000001	8aa6ee76-5dce-49f5-8f2e-154c9a90e538
22222222-2222-2222-2222-000000000001	82c81996-166e-4892-8d47-a7b187e121b2
22222222-2222-2222-2222-000000000001	3ba53d5f-64b2-46ed-bb6a-5ba8a663e3c1
22222222-2222-2222-2222-000000000003	3b2be31e-8b31-498c-8bde-9a0587688049
22222222-2222-2222-2222-000000000002	3b2be31e-8b31-498c-8bde-9a0587688049
22222222-2222-2222-2222-000000000001	3b2be31e-8b31-498c-8bde-9a0587688049
22222222-2222-2222-2222-000000000001	e2ca3b50-0252-4b8b-a55a-95098bd956cc
22222222-2222-2222-2222-000000000002	05c9bb12-f2c6-4bf7-ab3e-7bfa3c0c80b3
22222222-2222-2222-2222-000000000001	05c9bb12-f2c6-4bf7-ab3e-7bfa3c0c80b3
22222222-2222-2222-2222-000000000003	4e1f77a1-6a9c-49a0-adf6-cc52c469ee18
22222222-2222-2222-2222-000000000002	4e1f77a1-6a9c-49a0-adf6-cc52c469ee18
22222222-2222-2222-2222-000000000001	4e1f77a1-6a9c-49a0-adf6-cc52c469ee18
22222222-2222-2222-2222-000000000002	c6d2b046-ea1d-4c6b-a108-c4383fa2423a
22222222-2222-2222-2222-000000000001	c6d2b046-ea1d-4c6b-a108-c4383fa2423a
22222222-2222-2222-2222-000000000003	9b07dd13-5801-4066-b66d-1c064eac2635
22222222-2222-2222-2222-000000000002	9b07dd13-5801-4066-b66d-1c064eac2635
22222222-2222-2222-2222-000000000001	9b07dd13-5801-4066-b66d-1c064eac2635
22222222-2222-2222-2222-000000000001	5d407fc9-681c-4c5a-bac3-deb36bcd9170
22222222-2222-2222-2222-000000000003	f267fb23-81ea-4692-8616-b7d400db2f07
22222222-2222-2222-2222-000000000002	f267fb23-81ea-4692-8616-b7d400db2f07
22222222-2222-2222-2222-000000000001	f267fb23-81ea-4692-8616-b7d400db2f07
22222222-2222-2222-2222-000000000004	c9867c98-0ff1-4bb4-aa3a-aa81901c3fcf
22222222-2222-2222-2222-000000000003	c9867c98-0ff1-4bb4-aa3a-aa81901c3fcf
22222222-2222-2222-2222-000000000001	c9867c98-0ff1-4bb4-aa3a-aa81901c3fcf
22222222-2222-2222-2222-000000000001	8349f323-67d4-4f42-a13b-feacf1c16e48
22222222-2222-2222-2222-000000000003	add5c620-6c43-44ad-9f32-cd3baa86d4e7
22222222-2222-2222-2222-000000000002	add5c620-6c43-44ad-9f32-cd3baa86d4e7
22222222-2222-2222-2222-000000000001	add5c620-6c43-44ad-9f32-cd3baa86d4e7
22222222-2222-2222-2222-000000000001	73fb5451-c1b0-49d1-8ae9-dbd840dbc48a
22222222-2222-2222-2222-000000000002	2b078f15-0266-4377-b9da-152d18bcbc5c
22222222-2222-2222-2222-000000000001	2b078f15-0266-4377-b9da-152d18bcbc5c
22222222-2222-2222-2222-000000000003	4384d10f-083b-47b9-bd50-9125159f4555
22222222-2222-2222-2222-000000000002	4384d10f-083b-47b9-bd50-9125159f4555
22222222-2222-2222-2222-000000000001	4384d10f-083b-47b9-bd50-9125159f4555
22222222-2222-2222-2222-000000000001	a9644723-4eb4-4616-aab0-3796e2b442ce
22222222-2222-2222-2222-000000000001	5518f0fe-6275-4a24-a464-2b66102e3f84
22222222-2222-2222-2222-000000000003	bc20c8b2-12fa-4e8d-a40f-0314151f10a0
22222222-2222-2222-2222-000000000002	bc20c8b2-12fa-4e8d-a40f-0314151f10a0
22222222-2222-2222-2222-000000000001	bc20c8b2-12fa-4e8d-a40f-0314151f10a0
22222222-2222-2222-2222-000000000001	8dac7ecc-d635-4737-ad01-ae47c8eed9c6
22222222-2222-2222-2222-000000000002	58eafe80-df97-4b24-86f4-fefddaec281c
22222222-2222-2222-2222-000000000001	58eafe80-df97-4b24-86f4-fefddaec281c
22222222-2222-2222-2222-000000000003	9f8414d6-15a4-42ee-a4d8-c13e321d079c
22222222-2222-2222-2222-000000000001	9f8414d6-15a4-42ee-a4d8-c13e321d079c
22222222-2222-2222-2222-000000000001	8eaff0d0-7350-4680-9455-5f2e9817b8bb
22222222-2222-2222-2222-000000000003	2d4cc9cb-a435-4e55-add7-2b2f3126ff09
22222222-2222-2222-2222-000000000002	2d4cc9cb-a435-4e55-add7-2b2f3126ff09
22222222-2222-2222-2222-000000000001	2d4cc9cb-a435-4e55-add7-2b2f3126ff09
22222222-2222-2222-2222-000000000001	3150e44d-af3b-4d29-8248-bb6d4c65afb8
22222222-2222-2222-2222-000000000001	8691b165-5200-4f53-8e43-56b662ce0066
22222222-2222-2222-2222-000000000004	4899dc7a-b9fe-4d83-bf36-f0d387a9c21a
22222222-2222-2222-2222-000000000003	4899dc7a-b9fe-4d83-bf36-f0d387a9c21a
22222222-2222-2222-2222-000000000001	4899dc7a-b9fe-4d83-bf36-f0d387a9c21a
22222222-2222-2222-2222-000000000003	b0180953-f448-414d-ad85-da241337d645
22222222-2222-2222-2222-000000000002	b0180953-f448-414d-ad85-da241337d645
22222222-2222-2222-2222-000000000001	b0180953-f448-414d-ad85-da241337d645
22222222-2222-2222-2222-000000000002	3e8eefd9-b190-4b3f-9ea4-9513c6a99a44
22222222-2222-2222-2222-000000000001	3e8eefd9-b190-4b3f-9ea4-9513c6a99a44
22222222-2222-2222-2222-000000000001	6d2fef74-662d-4394-9aef-8e5d9b672656
22222222-2222-2222-2222-000000000001	b75a01ec-168d-4b45-b3e5-ac34889e3d38
22222222-2222-2222-2222-000000000001	ce4d5fc7-4d69-4b6d-830d-ca5319294c3f
22222222-2222-2222-2222-000000000002	eed74f72-b2e7-4f98-8053-44ceb2ce5b2c
22222222-2222-2222-2222-000000000001	eed74f72-b2e7-4f98-8053-44ceb2ce5b2c
22222222-2222-2222-2222-000000000001	ef5c4e86-a1c2-4f7f-8036-d5a4912db95e
22222222-2222-2222-2222-000000000001	5964796f-37dd-46e1-a037-bc24a5d7bc1e
\.


--
-- Data for Name: roles; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.roles (id, tenant_id, name) FROM stdin;
22222222-2222-2222-2222-000000000001	11111111-1111-1111-1111-111111111111	owner
22222222-2222-2222-2222-000000000002	11111111-1111-1111-1111-111111111111	manager
22222222-2222-2222-2222-000000000003	11111111-1111-1111-1111-111111111111	supervisor
22222222-2222-2222-2222-000000000004	11111111-1111-1111-1111-111111111111	worker
\.


--
-- Data for Name: sessions; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.sessions (id, user_id, tenant_id, token_hash, csrf_token, created_at, expires_at, revoked_at) FROM stdin;
fc0bb5a2-c6df-498a-9b62-8f2569c3f6e4	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	c71af378da301bda7613e4cf82812f8d58a5337de5cc5154ab013881e7fd56fe	8Z_ZhQ8o5tnDof6OSy0BSkAd79Z18Vs3ksUbcWQWiRo	2026-12-11 10:01:13.295867+00	2026-12-12 10:01:13.295865+00	\N
12c1cb56-254c-40de-87c2-03c39450786a	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	4346e5ad8db7989cfedcbcfcc94873a6d16e4153b49e1f936aa539654d9aac76	ew7FSE918Tw4l1y21AnlpwgvahC3dPITWQyPGAcMZxs	2026-12-11 10:07:47.961541+00	2026-12-12 10:07:47.96154+00	\N
f4a2f0ae-f2a8-417b-b13a-e22b109ed012	33333333-3333-3333-3333-000000000002	11111111-1111-1111-1111-111111111111	56c17d2d93f7d30d01cf7bab65e8523c38e0583fcdf1588591dd8c6145e25f1d	Vxt1C-GCqDJRyZVx8rqCXZR_Mgdt8_5PHn5QMSR0S9o	2026-12-11 10:08:36.925751+00	2026-12-12 10:08:36.925734+00	\N
c0ad46c7-09a4-42f6-9248-7903f576f931	33333333-3333-3333-3333-000000000003	11111111-1111-1111-1111-111111111111	4eda246b7e59059496b58f38809ff998e0b06554c68cd1e98b53ce4d429949da	-el01ig1kO_0pYy05OiHAs_ny3BIDmiWwiEnaFNU8zM	2026-12-11 10:08:36.981439+00	2026-12-12 10:08:36.981429+00	\N
586e2489-1e5e-46ee-88f7-a62b03abe3c9	33333333-3333-3333-3333-000000000004	11111111-1111-1111-1111-111111111111	a9fa5284ff7c95e1edfb7bdf760762ca82bdaa2081b76dbd8865e9f66d421c48	ZgiGQDPgtdiNVRUzooc4PkQfMTOUf_fx_5qHXzwJSXk	2026-12-11 10:08:37.013855+00	2026-12-12 10:08:37.013854+00	\N
000560b9-19a9-4358-bfd8-c811625a8676	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	6369335375fc10741a41324c22950137f97bbedda4a33d50387b882f13ed3333	0Tkd9uBdVW4kqeX0DNA-Ey-xUVUHfSO-qbPfQXcuhoA	2026-12-11 10:09:11.043985+00	2026-12-12 10:09:11.043962+00	\N
b720095b-81d0-4367-8663-60526aa68259	33333333-3333-3333-3333-000000000002	11111111-1111-1111-1111-111111111111	2603b1e7241f4e7124b7484940a6d10146eb3ff52b99e2bb2e95ddf7a057c4d6	5ZCOLVcdjNTfUMOV2-Qx1SMJw3gX1cYwxEEaFkDkRYs	2026-12-11 10:09:14.899783+00	2026-12-12 10:09:14.899781+00	\N
478671a4-6764-4044-87c5-9451a62fbe15	33333333-3333-3333-3333-000000000004	11111111-1111-1111-1111-111111111111	14d0b46d87c9355df1cde65c0dacb209e2f1e3ce9245194f80488a3c998ed762	4hQ6GYZoLnrUsSgwzd5J7Gi2iJ6Gh9iM0PTf3lWueCc	2026-12-11 10:09:18.174732+00	2026-12-12 10:09:18.174731+00	\N
dfb47e8b-0ef3-49f6-9c1a-34b5aba42c12	33333333-3333-3333-3333-000000000004	11111111-1111-1111-1111-111111111111	454bcfe609823569d64bc48e7bea9562805c5b84fb5b8a6ad4449f48db96d839	qLqJ6X7VPOP_tscVZ24852jm-0Aq1AoiSDidCTy1sTU	2026-12-11 10:10:05.83416+00	2026-12-12 10:10:05.834134+00	\N
b1afe768-fd08-48fc-bcbe-6afb05af2f30	33333333-3333-3333-3333-000000000004	11111111-1111-1111-1111-111111111111	5291d46ec7044163a952611cdded85887b9acc4ece890f966056a3e10f0e1d21	mKNQL2Jf7vrqJABNQAeEVub2diewBT-LRGFD_ZaXuik	2026-12-11 10:11:51.863284+00	2026-12-12 10:11:51.863282+00	\N
c4837ab2-26b7-49f7-9703-8d332a286903	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	60ee622adddca1cf14f637844030f83ca1a09fced8477a5405d53f8eaa2aeefd	pVMqgqjkJ8yngdfF9RxQD0hTZVgnUHnf6_7bLtQ8RZg	2026-12-11 10:12:01.825081+00	2026-12-12 10:12:01.82508+00	\N
111ee2ed-8bdf-4af0-9cb4-a00bcbf47935	33333333-3333-3333-3333-000000000002	11111111-1111-1111-1111-111111111111	98a1dd4a1bf48564043af7329a748a8df52f5f23d83dc3d7c5c1c3e6567904b0	cGsWTn2GRAFYgVZyU-mmTLHfRHxRgbRBlRAQA5mWeZs	2026-12-11 10:12:05.585707+00	2026-12-12 10:12:05.585705+00	\N
152e0971-fa34-4a38-86ed-772c55f1fe55	33333333-3333-3333-3333-000000000004	11111111-1111-1111-1111-111111111111	07406f845b6b40be6ca9e8a25682c6f61b08f4db106f839721135519e86a5600	DVOFre-1mHJ7RbXc1w1sVQ2l51imfdldyOY_0QjkbMY	2026-12-11 10:12:08.235696+00	2026-12-12 10:12:08.235694+00	\N
737376cd-f353-4d73-a325-8e6cda3fa22b	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	fd4f14a2fc058a49dea0ed541743c04aae6a665c35b41a45e06d0ecf68720762	iNucti7Jee7WEKPhIQLpY0sYTUwgyEvzytfFd2OzoBA	2026-12-11 10:34:47.308768+00	2026-12-12 10:34:47.308755+00	\N
7f8b882b-ef20-4acc-a704-60189b828285	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	3ecdcd5231af5da03a120a37d4fa3462fb97ed15cf47f94dd80b54d72bf06962	-7_OiL6mZEJWg1mnrhBsaIJQSDWWvphFcehnJw-gzYw	2026-12-11 12:02:52.227314+00	2026-12-12 12:02:52.227313+00	\N
dc26d17c-fb38-44dc-a4f7-1afad83fd29b	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	fc5e5b7eaa79b224fd9cf905e3d49a9aa3b6a3fc823192c09dacd0411fede037	Y-fMp9B7ceGfC7_PYIkR4wjDq9-VJAwbUPOcRGlCti8	2026-12-11 12:14:35.688974+00	2026-12-12 12:14:35.68897+00	\N
abcb1fd4-d348-4240-a5d4-035e60df506a	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	67af361d7a3f665427637720ff1b912c44ef1a78773d0bff7caa0a265b9c541a	3E2f05LAY7klCAm7yfPBGzINKWotIhwIFkBwkq4um1g	2026-12-11 12:43:19.596078+00	2026-12-12 12:43:19.596077+00	\N
02cce22f-c291-4de8-b816-454f5ae39235	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	2151c18d3df8c0271718a5ec2ea740f6fd5afe4a6af20625d2b89e0105f812a0	IiFCwfIahOR_PdHwiOnxdqpFszYiHN9WXizKGiyEjI8	2026-12-11 12:46:27.444198+00	2026-12-12 12:46:27.444197+00	\N
5620e61b-fab6-4ea5-8c72-fa6e6db4a3cc	33333333-3333-3333-3333-000000000001	11111111-1111-1111-1111-111111111111	cb4bd115297d7d01633024ea139ea8be8e2cb90cafaec8ad9acbddbdbd92869e	nRFFau_aR7Zuz3h8-2Z4ROHtGstMwMF4hxGYPPZ9ckk	2026-12-11 16:17:48.62229+00	2026-12-12 16:17:48.622289+00	\N
\.


--
-- Data for Name: stock_movements; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.stock_movements (id, tenant_id, item_id, lot_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id, movement_at, created_at) FROM stdin;
f1000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000001	3200	egg_collection	ee000000-0000-0000-0000-000000000001	seed_col1_a	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.220359+00	2026-12-11 10:00:19.220359+00
f1000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000001	800	egg_collection	ee000000-0000-0000-0000-000000000001	seed_col1_b	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.220359+00	2026-12-11 10:00:19.220359+00
f1000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000003	\N	66666666-6666-6666-6666-000000000001	200	egg_collection	ee000000-0000-0000-0000-000000000001	seed_col1_c	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.220359+00	2026-12-11 10:00:19.220359+00
f1000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000001	2900	egg_collection	ee000000-0000-0000-0000-000000000002	seed_col2_a	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.220359+00	2026-12-11 10:00:19.220359+00
f1000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000001	600	egg_collection	ee000000-0000-0000-0000-000000000002	seed_col2_b	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.220359+00	2026-12-11 10:00:19.220359+00
f1000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000001	3400	egg_collection	ee000000-0000-0000-0000-000000000003	seed_col3_a	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.220359+00	2026-12-11 10:00:19.220359+00
f1000000-0000-0000-0000-000000000007	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000001	750	egg_collection	ee000000-0000-0000-0000-000000000003	seed_col3_b	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.220359+00	2026-12-11 10:00:19.220359+00
f3000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000001	-2000	egg_transfer_out	f2000000-0000-0000-0000-000000000001	seed_xfer_out_1	33333333-3333-3333-3333-000000000003	2026-12-11 10:00:19.221859+00	2026-12-11 10:00:19.221859+00
f3000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000003	2000	egg_transfer_in	f2000000-0000-0000-0000-000000000001	seed_xfer_in_1	33333333-3333-3333-3333-000000000001	2026-12-11 10:00:19.221859+00	2026-12-11 10:00:19.221859+00
f6000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000003	-500	egg_sale	f4000000-0000-0000-0000-000000000001	seed_sale_1_a	33333333-3333-3333-3333-000000000001	2026-12-11 10:00:19.22344+00	2026-12-11 10:00:19.22344+00
a6000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000010	a4000000-0000-0000-0000-000000000001	66666666-6666-6666-6666-000000000003	500	goods_receipt	a5000000-0000-0000-0000-000000000001	seed_gr_feed_1	33333333-3333-3333-3333-000000000001	2026-12-11 10:00:19.227438+00	2026-12-11 10:00:19.227438+00
451c262d-2c9a-4f01-b22f-42c0c03c47a7	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000010	\N	66666666-6666-6666-6666-000000000003	-10	feed_issue_out	bc72599a-1848-41e9-a3d7-0756bb3f2e14	feed_issue_out:bc72599a-1848-41e9-a3d7-0756bb3f2e14	33333333-3333-3333-3333-000000000001	2026-12-11 10:07:47.998341+00	2026-12-11 10:07:47.998341+00
cc2c8c8a-5eb9-4aeb-9b29-198309460bb2	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000010	\N	66666666-6666-6666-6666-000000000001	10	feed_issue_in	bc72599a-1848-41e9-a3d7-0756bb3f2e14	feed_issue_in:bc72599a-1848-41e9-a3d7-0756bb3f2e14	33333333-3333-3333-3333-000000000001	2026-12-11 10:07:47.998341+00	2026-12-11 10:07:47.998341+00
f1000000-0000-0000-0000-000000000020	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000002	2800	egg_collection	ee000000-0000-0000-0000-000000000020	seed_colB01_a	33333333-3333-3333-3333-000000000004	2026-12-11 10:50:48.52568+00	2026-12-11 10:50:48.52568+00
f1000000-0000-0000-0000-000000000021	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000002	650	egg_collection	ee000000-0000-0000-0000-000000000020	seed_colB01_b	33333333-3333-3333-3333-000000000004	2026-12-11 10:50:48.52568+00	2026-12-11 10:50:48.52568+00
f1000000-0000-0000-0000-000000000022	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000002	2750	egg_collection	ee000000-0000-0000-0000-000000000021	seed_colB02_a	33333333-3333-3333-3333-000000000004	2026-12-11 10:50:48.52568+00	2026-12-11 10:50:48.52568+00
f1000000-0000-0000-0000-000000000023	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000002	620	egg_collection	ee000000-0000-0000-0000-000000000021	seed_colB02_b	33333333-3333-3333-3333-000000000004	2026-12-11 10:50:48.52568+00	2026-12-11 10:50:48.52568+00
f3000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000001	-4000	egg_transfer_out	f2000000-0000-0000-0000-000000000002	seed_xfer_out_2	33333333-3333-3333-3333-000000000003	2026-12-11 10:50:48.531884+00	2026-12-11 10:50:48.531884+00
f3000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000003	4000	egg_transfer_in	f2000000-0000-0000-0000-000000000002	seed_xfer_in_2	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.531884+00	2026-12-11 10:50:48.531884+00
f3000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000002	-3000	egg_transfer_out	f2000000-0000-0000-0000-000000000003	seed_xfer_out_3	33333333-3333-3333-3333-000000000003	2026-12-11 10:50:48.531884+00	2026-12-11 10:50:48.531884+00
f3000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000003	3000	egg_transfer_in	f2000000-0000-0000-0000-000000000003	seed_xfer_in_3	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.531884+00	2026-12-11 10:50:48.531884+00
f3000000-0000-0000-0000-000000000007	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000001	-2000	egg_transfer_out	f2000000-0000-0000-0000-000000000004	seed_xfer_out_4	33333333-3333-3333-3333-000000000003	2026-12-11 10:50:48.531884+00	2026-12-11 10:50:48.531884+00
f3000000-0000-0000-0000-000000000008	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000003	2000	egg_transfer_in	f2000000-0000-0000-0000-000000000004	seed_xfer_in_4	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.531884+00	2026-12-11 10:50:48.531884+00
f6000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000003	-500	egg_sale	f4000000-0000-0000-0000-000000000001	seed_sale_1_b	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.536149+00	2026-12-11 10:50:48.536149+00
f6000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000003	-1500	egg_sale	f4000000-0000-0000-0000-000000000002	seed_sale_2_a	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.536149+00	2026-12-11 10:50:48.536149+00
f6000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000003	-1000	egg_sale	f4000000-0000-0000-0000-000000000003	seed_sale_3_a	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.536149+00	2026-12-11 10:50:48.536149+00
f6000000-0000-0000-0000-000000000005	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000003	-800	egg_sale	f4000000-0000-0000-0000-000000000003	seed_sale_3_b	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.536149+00	2026-12-11 10:50:48.536149+00
f6000000-0000-0000-0000-000000000006	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000003	-1200	egg_sale	f4000000-0000-0000-0000-000000000004	seed_sale_4_a	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.536149+00	2026-12-11 10:50:48.536149+00
f6000000-0000-0000-0000-000000000007	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000003	-600	egg_sale	f4000000-0000-0000-0000-000000000004	seed_sale_4_b	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.536149+00	2026-12-11 10:50:48.536149+00
f6000000-0000-0000-0000-000000000008	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000001	\N	66666666-6666-6666-6666-000000000003	-1800	egg_sale	f4000000-0000-0000-0000-000000000005	seed_sale_5_a	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.536149+00	2026-12-11 10:50:48.536149+00
f6000000-0000-0000-0000-000000000009	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000002	\N	66666666-6666-6666-6666-000000000003	-400	egg_sale	f4000000-0000-0000-0000-000000000005	seed_sale_5_b	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.536149+00	2026-12-11 10:50:48.536149+00
a6000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000010	a4000000-0000-0000-0000-000000000002	66666666-6666-6666-6666-000000000003	600	goods_receipt	a5000000-0000-0000-0000-000000000002	seed_gr_feed_2	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.549398+00	2026-12-11 10:50:48.549398+00
a6000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	cc000000-0000-0000-0000-000000000011	a4000000-0000-0000-0000-000000000003	66666666-6666-6666-6666-000000000003	400	goods_receipt	a5000000-0000-0000-0000-000000000003	seed_gr_feed_3	33333333-3333-3333-3333-000000000001	2026-12-11 10:50:48.549398+00	2026-12-11 10:50:48.549398+00
\.


--
-- Data for Name: suppliers; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.suppliers (id, tenant_id, code, name, contact, address, is_active, created_at) FROM stdin;
a1000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	SUP-001	Patel Feed Mills	+91 98765 43210	\N	t	2026-12-11 10:00:19.224085+00
a1000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	SUP-002	Gujarat Agro Supplies	+91 98765 12345	\N	t	2026-12-11 10:50:48.536988+00
\.


--
-- Data for Name: tax_codes; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.tax_codes (id, tenant_id, code, name, rate, is_active, created_at) FROM stdin;
\.


--
-- Data for Name: tenant_memberships; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.tenant_memberships (id, tenant_id, user_id, created_at) FROM stdin;
44444444-4444-4444-4444-000000000001	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000001	2026-12-11 10:00:19.207615+00
44444444-4444-4444-4444-000000000002	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000002	2026-12-11 10:00:19.207615+00
44444444-4444-4444-4444-000000000003	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000003	2026-12-11 10:00:19.207615+00
44444444-4444-4444-4444-000000000004	11111111-1111-1111-1111-111111111111	33333333-3333-3333-3333-000000000004	2026-12-11 10:00:19.207615+00
\.


--
-- Data for Name: tenants; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.tenants (id, name, created_at) FROM stdin;
11111111-1111-1111-1111-111111111111	Patel Poultry Farm	2026-12-11 10:00:19.203355+00
\.


--
-- Data for Name: unit_conversions; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.unit_conversions (id, tenant_id, from_unit_id, to_unit_id, factor, created_at) FROM stdin;
\.


--
-- Data for Name: units_of_measure; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.units_of_measure (id, tenant_id, code, name, created_at) FROM stdin;
aa000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	egg	Egg	2026-12-11 10:00:19.216381+00
aa000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	kg	Kilogram	2026-12-11 10:00:19.216381+00
aa000000-0000-0000-0000-000000000003	11111111-1111-1111-1111-111111111111	g	Gram	2026-12-11 10:00:19.216381+00
aa000000-0000-0000-0000-000000000004	11111111-1111-1111-1111-111111111111	bag_50kg	Bag (50 kg)	2026-12-11 10:00:19.216381+00
\.


--
-- Data for Name: user_assignments; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.user_assignments (id, tenant_id, tenant_membership_id, scope_type, scope_id) FROM stdin;
77777777-7777-7777-7777-000000000001	11111111-1111-1111-1111-111111111111	44444444-4444-4444-4444-000000000002	facility	66666666-6666-6666-6666-000000000001
77777777-7777-7777-7777-000000000002	11111111-1111-1111-1111-111111111111	44444444-4444-4444-4444-000000000002	facility	66666666-6666-6666-6666-000000000002
77777777-7777-7777-7777-000000000003	11111111-1111-1111-1111-111111111111	44444444-4444-4444-4444-000000000003	facility	66666666-6666-6666-6666-000000000001
77777777-7777-7777-7777-000000000004	11111111-1111-1111-1111-111111111111	44444444-4444-4444-4444-000000000004	facility	66666666-6666-6666-6666-000000000001
77777777-7777-7777-7777-000000000005	11111111-1111-1111-1111-111111111111	44444444-4444-4444-4444-000000000002	facility	66666666-6666-6666-6666-000000000004
\.


--
-- Data for Name: user_roles; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.user_roles (tenant_membership_id, role_id) FROM stdin;
44444444-4444-4444-4444-000000000001	22222222-2222-2222-2222-000000000001
44444444-4444-4444-4444-000000000002	22222222-2222-2222-2222-000000000002
44444444-4444-4444-4444-000000000003	22222222-2222-2222-2222-000000000003
44444444-4444-4444-4444-000000000004	22222222-2222-2222-2222-000000000004
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.users (id, email, password_hash, display_name, created_at) FROM stdin;
33333333-3333-3333-3333-000000000001	aryan@patel.poltry	$argon2id$v=19$m=19456,t=2,p=1$Ee+C3hQcZ4Pz2uXnCj84uA$2wj/vEhSBlp19MebI8w7sxedmqVfYJZisUF5adEBhuU	Aryan Patel	2026-12-11 10:00:19.206892+00
33333333-3333-3333-3333-000000000002	aryan+manager@patel.poltry	$argon2id$v=19$m=19456,t=2,p=1$Ee+C3hQcZ4Pz2uXnCj84uA$2wj/vEhSBlp19MebI8w7sxedmqVfYJZisUF5adEBhuU	Priya Patel	2026-12-11 10:00:19.206892+00
33333333-3333-3333-3333-000000000003	aryan+supervisor@patel.poltry	$argon2id$v=19$m=19456,t=2,p=1$Ee+C3hQcZ4Pz2uXnCj84uA$2wj/vEhSBlp19MebI8w7sxedmqVfYJZisUF5adEBhuU	Ravi Patel	2026-12-11 10:00:19.206892+00
33333333-3333-3333-3333-000000000004	aryan+worker@patel.poltry	$argon2id$v=19$m=19456,t=2,p=1$Ee+C3hQcZ4Pz2uXnCj84uA$2wj/vEhSBlp19MebI8w7sxedmqVfYJZisUF5adEBhuU	Suresh Patel	2026-12-11 10:00:19.206892+00
\.


--
-- Data for Name: vaccination_records; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.vaccination_records (id, tenant_id, schedule_id, vaccine_id, batch_id, facility_id, vaccinated_at, birds_vaccinated, administered_by, notes, created_at) FROM stdin;
\.


--
-- Data for Name: vaccination_schedules; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.vaccination_schedules (id, tenant_id, vaccine_id, batch_id, scheduled_date, age_days, notes, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: vaccines; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.vaccines (id, tenant_id, code, name, is_active, created_at) FROM stdin;
a3000000-0000-0000-0000-000000000001	11111111-1111-1111-1111-111111111111	VAC-001	Newcastle Disease (ND)	t	2026-12-11 10:00:19.225049+00
a3000000-0000-0000-0000-000000000002	11111111-1111-1111-1111-111111111111	VAC-002	Infectious Bronchitis (IB)	t	2026-12-11 10:50:48.541972+00
\.


--
-- Data for Name: veterinarian_visits; Type: TABLE DATA; Schema: public; Owner: farmops
--

COPY public.veterinarian_visits (id, tenant_id, facility_id, visit_date, veterinarian, purpose, findings, recorded_by, created_at) FROM stdin;
\.


--
-- Name: accounting_periods accounting_periods_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.accounting_periods
    ADD CONSTRAINT accounting_periods_pkey PRIMARY KEY (id);


--
-- Name: accounting_periods accounting_periods_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.accounting_periods
    ADD CONSTRAINT accounting_periods_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- Name: bank_accounts bank_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.bank_accounts
    ADD CONSTRAINT bank_accounts_pkey PRIMARY KEY (id);


--
-- Name: bank_accounts bank_accounts_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.bank_accounts
    ADD CONSTRAINT bank_accounts_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: batch_placements batch_placements_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_placements
    ADD CONSTRAINT batch_placements_pkey PRIMARY KEY (id);


--
-- Name: batch_transfers batch_transfers_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_transfers
    ADD CONSTRAINT batch_transfers_pkey PRIMARY KEY (id);


--
-- Name: batches batches_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_pkey PRIMARY KEY (id);


--
-- Name: batches batches_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: batches batches_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: chart_of_accounts chart_of_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_pkey PRIMARY KEY (id);


--
-- Name: chart_of_accounts chart_of_accounts_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: chart_of_accounts chart_of_accounts_tenant_id_legal_entity_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_tenant_id_legal_entity_id_code_key UNIQUE (tenant_id, legal_entity_id, code);


--
-- Name: customers customers_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_pkey PRIMARY KEY (id);


--
-- Name: customers customers_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: customers customers_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: document_sequences document_sequences_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.document_sequences
    ADD CONSTRAINT document_sequences_pkey PRIMARY KEY (id);


--
-- Name: document_sequences document_sequences_tenant_id_legal_entity_id_doc_type_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.document_sequences
    ADD CONSTRAINT document_sequences_tenant_id_legal_entity_id_doc_type_key UNIQUE (tenant_id, legal_entity_id, doc_type);


--
-- Name: egg_collection_lines egg_collection_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_lines
    ADD CONSTRAINT egg_collection_lines_pkey PRIMARY KEY (id);


--
-- Name: egg_collection_sessions egg_collection_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_sessions
    ADD CONSTRAINT egg_collection_sessions_pkey PRIMARY KEY (id);


--
-- Name: egg_collection_sessions egg_collection_sessions_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_sessions
    ADD CONSTRAINT egg_collection_sessions_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: egg_collection_sessions egg_collection_sessions_tenant_id_idempotency_key_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_sessions
    ADD CONSTRAINT egg_collection_sessions_tenant_id_idempotency_key_key UNIQUE (tenant_id, idempotency_key);


--
-- Name: egg_grades egg_grades_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_grades
    ADD CONSTRAINT egg_grades_pkey PRIMARY KEY (id);


--
-- Name: egg_grades egg_grades_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_grades
    ADD CONSTRAINT egg_grades_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: egg_grades egg_grades_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_grades
    ADD CONSTRAINT egg_grades_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: egg_rejections egg_rejections_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_rejections
    ADD CONSTRAINT egg_rejections_pkey PRIMARY KEY (id);


--
-- Name: egg_sale_lines egg_sale_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sale_lines
    ADD CONSTRAINT egg_sale_lines_pkey PRIMARY KEY (id);


--
-- Name: egg_sales egg_sales_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sales
    ADD CONSTRAINT egg_sales_pkey PRIMARY KEY (id);


--
-- Name: egg_sales egg_sales_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sales
    ADD CONSTRAINT egg_sales_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: egg_sales egg_sales_tenant_id_idempotency_key_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sales
    ADD CONSTRAINT egg_sales_tenant_id_idempotency_key_key UNIQUE (tenant_id, idempotency_key);


--
-- Name: egg_transfer_requests egg_transfer_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_transfer_requests
    ADD CONSTRAINT egg_transfer_requests_pkey PRIMARY KEY (id);


--
-- Name: egg_transfer_requests egg_transfer_requests_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_transfer_requests
    ADD CONSTRAINT egg_transfer_requests_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: egg_transfer_requests egg_transfer_requests_tenant_id_idempotency_key_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_transfer_requests
    ADD CONSTRAINT egg_transfer_requests_tenant_id_idempotency_key_key UNIQUE (tenant_id, idempotency_key);


--
-- Name: facilities facilities_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.facilities
    ADD CONSTRAINT facilities_pkey PRIMARY KEY (id);


--
-- Name: facilities facilities_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.facilities
    ADD CONSTRAINT facilities_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: farms farms_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.farms
    ADD CONSTRAINT farms_pkey PRIMARY KEY (id);


--
-- Name: farms farms_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.farms
    ADD CONSTRAINT farms_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: feed_consumption feed_consumption_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_consumption
    ADD CONSTRAINT feed_consumption_pkey PRIMARY KEY (id);


--
-- Name: feed_consumption feed_consumption_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_consumption
    ADD CONSTRAINT feed_consumption_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: feed_consumption feed_consumption_tenant_id_idempotency_key_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_consumption
    ADD CONSTRAINT feed_consumption_tenant_id_idempotency_key_key UNIQUE (tenant_id, idempotency_key);


--
-- Name: feed_issues feed_issues_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_pkey PRIMARY KEY (id);


--
-- Name: feed_issues feed_issues_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: feed_issues feed_issues_tenant_id_idempotency_key_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_tenant_id_idempotency_key_key UNIQUE (tenant_id, idempotency_key);


--
-- Name: fiscal_years fiscal_years_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.fiscal_years
    ADD CONSTRAINT fiscal_years_pkey PRIMARY KEY (id);


--
-- Name: fiscal_years fiscal_years_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.fiscal_years
    ADD CONSTRAINT fiscal_years_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: goods_receipt_lines goods_receipt_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipt_lines
    ADD CONSTRAINT goods_receipt_lines_pkey PRIMARY KEY (id);


--
-- Name: goods_receipts goods_receipts_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipts
    ADD CONSTRAINT goods_receipts_pkey PRIMARY KEY (id);


--
-- Name: goods_receipts goods_receipts_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipts
    ADD CONSTRAINT goods_receipts_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: health_events health_events_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.health_events
    ADD CONSTRAINT health_events_pkey PRIMARY KEY (id);


--
-- Name: health_events health_events_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.health_events
    ADD CONSTRAINT health_events_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: inventory_categories inventory_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_categories
    ADD CONSTRAINT inventory_categories_pkey PRIMARY KEY (id);


--
-- Name: inventory_categories inventory_categories_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_categories
    ADD CONSTRAINT inventory_categories_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: inventory_categories inventory_categories_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_categories
    ADD CONSTRAINT inventory_categories_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: inventory_items inventory_items_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_items
    ADD CONSTRAINT inventory_items_pkey PRIMARY KEY (id);


--
-- Name: inventory_items inventory_items_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_items
    ADD CONSTRAINT inventory_items_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: inventory_items inventory_items_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_items
    ADD CONSTRAINT inventory_items_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: inventory_lots inventory_lots_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_lots
    ADD CONSTRAINT inventory_lots_pkey PRIMARY KEY (id);


--
-- Name: inventory_lots inventory_lots_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_lots
    ADD CONSTRAINT inventory_lots_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: journal_entries journal_entries_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_entries
    ADD CONSTRAINT journal_entries_pkey PRIMARY KEY (id);


--
-- Name: journal_entries journal_entries_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_entries
    ADD CONSTRAINT journal_entries_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: journal_entries journal_entries_tenant_id_idempotency_key_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_entries
    ADD CONSTRAINT journal_entries_tenant_id_idempotency_key_key UNIQUE (tenant_id, idempotency_key);


--
-- Name: journal_lines journal_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_lines
    ADD CONSTRAINT journal_lines_pkey PRIMARY KEY (id);


--
-- Name: legal_entities legal_entities_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.legal_entities
    ADD CONSTRAINT legal_entities_pkey PRIMARY KEY (id);


--
-- Name: legal_entities legal_entities_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.legal_entities
    ADD CONSTRAINT legal_entities_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: medicine_usage medicine_usage_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicine_usage
    ADD CONSTRAINT medicine_usage_pkey PRIMARY KEY (id);


--
-- Name: medicine_usage medicine_usage_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicine_usage
    ADD CONSTRAINT medicine_usage_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: medicine_usage medicine_usage_tenant_id_idempotency_key_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicine_usage
    ADD CONSTRAINT medicine_usage_tenant_id_idempotency_key_key UNIQUE (tenant_id, idempotency_key);


--
-- Name: medicines medicines_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicines
    ADD CONSTRAINT medicines_pkey PRIMARY KEY (id);


--
-- Name: medicines medicines_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicines
    ADD CONSTRAINT medicines_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: medicines medicines_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicines
    ADD CONSTRAINT medicines_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: mortality_records mortality_records_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.mortality_records
    ADD CONSTRAINT mortality_records_pkey PRIMARY KEY (id);


--
-- Name: mortality_records mortality_records_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.mortality_records
    ADD CONSTRAINT mortality_records_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: owner_dashboard_snapshot owner_dashboard_snapshot_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.owner_dashboard_snapshot
    ADD CONSTRAINT owner_dashboard_snapshot_pkey PRIMARY KEY (tenant_id, snapshot_date);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: payments payments_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: permissions permissions_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT permissions_code_key UNIQUE (code);


--
-- Name: permissions permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT permissions_pkey PRIMARY KEY (id);


--
-- Name: purchase_order_lines purchase_order_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.purchase_order_lines
    ADD CONSTRAINT purchase_order_lines_pkey PRIMARY KEY (id);


--
-- Name: purchase_orders purchase_orders_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_pkey PRIMARY KEY (id);


--
-- Name: purchase_orders purchase_orders_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: role_permissions role_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT role_permissions_pkey PRIMARY KEY (role_id, permission_id);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id);


--
-- Name: roles roles_tenant_id_name_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_tenant_id_name_key UNIQUE (tenant_id, name);


--
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- Name: sessions sessions_token_hash_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_token_hash_key UNIQUE (token_hash);


--
-- Name: stock_movements stock_movements_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.stock_movements
    ADD CONSTRAINT stock_movements_pkey PRIMARY KEY (id);


--
-- Name: stock_movements stock_movements_tenant_id_idempotency_key_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.stock_movements
    ADD CONSTRAINT stock_movements_tenant_id_idempotency_key_key UNIQUE (tenant_id, idempotency_key);


--
-- Name: suppliers suppliers_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_pkey PRIMARY KEY (id);


--
-- Name: suppliers suppliers_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: suppliers suppliers_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: tax_codes tax_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.tax_codes
    ADD CONSTRAINT tax_codes_pkey PRIMARY KEY (id);


--
-- Name: tax_codes tax_codes_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.tax_codes
    ADD CONSTRAINT tax_codes_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: tax_codes tax_codes_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.tax_codes
    ADD CONSTRAINT tax_codes_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: tenant_memberships tenant_memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_pkey PRIMARY KEY (id);


--
-- Name: tenant_memberships tenant_memberships_tenant_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_tenant_id_user_id_key UNIQUE (tenant_id, user_id);


--
-- Name: tenants tenants_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.tenants
    ADD CONSTRAINT tenants_pkey PRIMARY KEY (id);


--
-- Name: unit_conversions unit_conversions_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.unit_conversions
    ADD CONSTRAINT unit_conversions_pkey PRIMARY KEY (id);


--
-- Name: unit_conversions unit_conversions_tenant_id_from_unit_id_to_unit_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.unit_conversions
    ADD CONSTRAINT unit_conversions_tenant_id_from_unit_id_to_unit_id_key UNIQUE (tenant_id, from_unit_id, to_unit_id);


--
-- Name: units_of_measure units_of_measure_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.units_of_measure
    ADD CONSTRAINT units_of_measure_pkey PRIMARY KEY (id);


--
-- Name: units_of_measure units_of_measure_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.units_of_measure
    ADD CONSTRAINT units_of_measure_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: units_of_measure units_of_measure_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.units_of_measure
    ADD CONSTRAINT units_of_measure_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: user_assignments user_assignments_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.user_assignments
    ADD CONSTRAINT user_assignments_pkey PRIMARY KEY (id);


--
-- Name: user_roles user_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_pkey PRIMARY KEY (tenant_membership_id, role_id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: vaccination_records vaccination_records_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_records
    ADD CONSTRAINT vaccination_records_pkey PRIMARY KEY (id);


--
-- Name: vaccination_records vaccination_records_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_records
    ADD CONSTRAINT vaccination_records_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: vaccination_schedules vaccination_schedules_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_schedules
    ADD CONSTRAINT vaccination_schedules_pkey PRIMARY KEY (id);


--
-- Name: vaccination_schedules vaccination_schedules_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_schedules
    ADD CONSTRAINT vaccination_schedules_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: vaccines vaccines_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccines
    ADD CONSTRAINT vaccines_pkey PRIMARY KEY (id);


--
-- Name: vaccines vaccines_tenant_id_code_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccines
    ADD CONSTRAINT vaccines_tenant_id_code_key UNIQUE (tenant_id, code);


--
-- Name: vaccines vaccines_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccines
    ADD CONSTRAINT vaccines_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: veterinarian_visits veterinarian_visits_pkey; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.veterinarian_visits
    ADD CONSTRAINT veterinarian_visits_pkey PRIMARY KEY (id);


--
-- Name: veterinarian_visits veterinarian_visits_tenant_id_id_key; Type: CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.veterinarian_visits
    ADD CONSTRAINT veterinarian_visits_tenant_id_id_key UNIQUE (tenant_id, id);


--
-- Name: audit_logs_tenant_created_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX audit_logs_tenant_created_idx ON public.audit_logs USING btree (tenant_id, created_at);


--
-- Name: batch_placements_batch_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX batch_placements_batch_idx ON public.batch_placements USING btree (tenant_id, batch_id);


--
-- Name: batch_placements_facility_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX batch_placements_facility_idx ON public.batch_placements USING btree (tenant_id, facility_id);


--
-- Name: batch_transfers_batch_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX batch_transfers_batch_idx ON public.batch_transfers USING btree (tenant_id, batch_id);


--
-- Name: batch_transfers_from_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX batch_transfers_from_idx ON public.batch_transfers USING btree (tenant_id, from_facility_id);


--
-- Name: batch_transfers_to_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX batch_transfers_to_idx ON public.batch_transfers USING btree (tenant_id, to_facility_id);


--
-- Name: egg_lines_session_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX egg_lines_session_idx ON public.egg_collection_lines USING btree (tenant_id, session_id);


--
-- Name: egg_rejections_session_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX egg_rejections_session_idx ON public.egg_rejections USING btree (tenant_id, session_id);


--
-- Name: egg_sale_lines_sale_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX egg_sale_lines_sale_idx ON public.egg_sale_lines USING btree (tenant_id, sale_id);


--
-- Name: egg_sales_facility_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX egg_sales_facility_idx ON public.egg_sales USING btree (tenant_id, facility_id);


--
-- Name: egg_sessions_batch_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX egg_sessions_batch_idx ON public.egg_collection_sessions USING btree (tenant_id, batch_id);


--
-- Name: egg_sessions_facility_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX egg_sessions_facility_idx ON public.egg_collection_sessions USING btree (tenant_id, facility_id);


--
-- Name: egg_transfer_from_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX egg_transfer_from_idx ON public.egg_transfer_requests USING btree (tenant_id, from_facility_id);


--
-- Name: egg_transfer_to_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX egg_transfer_to_idx ON public.egg_transfer_requests USING btree (tenant_id, to_facility_id);


--
-- Name: facilities_tenant_farm_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX facilities_tenant_farm_idx ON public.facilities USING btree (tenant_id, farm_id);


--
-- Name: farms_tenant_id_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX farms_tenant_id_idx ON public.farms USING btree (tenant_id);


--
-- Name: inventory_items_category_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX inventory_items_category_idx ON public.inventory_items USING btree (tenant_id, category_id);


--
-- Name: inventory_lots_item_facility_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX inventory_lots_item_facility_idx ON public.inventory_lots USING btree (tenant_id, item_id, facility_id);


--
-- Name: journal_entries_period_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX journal_entries_period_idx ON public.journal_entries USING btree (tenant_id, period_id);


--
-- Name: journal_entries_source_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX journal_entries_source_idx ON public.journal_entries USING btree (tenant_id, source_type, source_id) WHERE (source_type IS NOT NULL);


--
-- Name: journal_lines_account_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX journal_lines_account_idx ON public.journal_lines USING btree (tenant_id, account_id);


--
-- Name: journal_lines_entry_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX journal_lines_entry_idx ON public.journal_lines USING btree (tenant_id, entry_id);


--
-- Name: legal_entities_tenant_id_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX legal_entities_tenant_id_idx ON public.legal_entities USING btree (tenant_id);


--
-- Name: mortality_batch_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX mortality_batch_idx ON public.mortality_records USING btree (tenant_id, batch_id);


--
-- Name: mortality_facility_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX mortality_facility_idx ON public.mortality_records USING btree (tenant_id, facility_id);


--
-- Name: mortality_status_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX mortality_status_idx ON public.mortality_records USING btree (tenant_id, status);


--
-- Name: sessions_user_id_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX sessions_user_id_idx ON public.sessions USING btree (user_id);


--
-- Name: stock_movements_item_facility_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX stock_movements_item_facility_idx ON public.stock_movements USING btree (tenant_id, item_id, facility_id);


--
-- Name: stock_movements_lot_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX stock_movements_lot_idx ON public.stock_movements USING btree (tenant_id, lot_id) WHERE (lot_id IS NOT NULL);


--
-- Name: stock_movements_reference_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX stock_movements_reference_idx ON public.stock_movements USING btree (tenant_id, reference_type, reference_id);


--
-- Name: tenant_memberships_user_id_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX tenant_memberships_user_id_idx ON public.tenant_memberships USING btree (user_id);


--
-- Name: user_assignments_membership_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX user_assignments_membership_idx ON public.user_assignments USING btree (tenant_membership_id);


--
-- Name: user_roles_role_id_idx; Type: INDEX; Schema: public; Owner: farmops
--

CREATE INDEX user_roles_role_id_idx ON public.user_roles USING btree (role_id);


--
-- Name: accounting_periods accounting_periods_tenant_id_fiscal_year_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.accounting_periods
    ADD CONSTRAINT accounting_periods_tenant_id_fiscal_year_id_fkey FOREIGN KEY (tenant_id, fiscal_year_id) REFERENCES public.fiscal_years(tenant_id, id);


--
-- Name: accounting_periods accounting_periods_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.accounting_periods
    ADD CONSTRAINT accounting_periods_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: bank_accounts bank_accounts_tenant_id_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.bank_accounts
    ADD CONSTRAINT bank_accounts_tenant_id_account_id_fkey FOREIGN KEY (tenant_id, account_id) REFERENCES public.chart_of_accounts(tenant_id, id);


--
-- Name: bank_accounts bank_accounts_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.bank_accounts
    ADD CONSTRAINT bank_accounts_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: bank_accounts bank_accounts_tenant_id_legal_entity_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.bank_accounts
    ADD CONSTRAINT bank_accounts_tenant_id_legal_entity_id_fkey FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES public.legal_entities(tenant_id, id);


--
-- Name: batch_placements batch_placements_placed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_placements
    ADD CONSTRAINT batch_placements_placed_by_fkey FOREIGN KEY (placed_by) REFERENCES public.users(id);


--
-- Name: batch_placements batch_placements_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_placements
    ADD CONSTRAINT batch_placements_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: batch_placements batch_placements_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_placements
    ADD CONSTRAINT batch_placements_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: batch_placements batch_placements_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_placements
    ADD CONSTRAINT batch_placements_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: batch_transfers batch_transfers_received_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_transfers
    ADD CONSTRAINT batch_transfers_received_by_fkey FOREIGN KEY (received_by) REFERENCES public.users(id);


--
-- Name: batch_transfers batch_transfers_requested_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_transfers
    ADD CONSTRAINT batch_transfers_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES public.users(id);


--
-- Name: batch_transfers batch_transfers_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_transfers
    ADD CONSTRAINT batch_transfers_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: batch_transfers batch_transfers_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_transfers
    ADD CONSTRAINT batch_transfers_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: batch_transfers batch_transfers_tenant_id_from_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_transfers
    ADD CONSTRAINT batch_transfers_tenant_id_from_facility_id_fkey FOREIGN KEY (tenant_id, from_facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: batch_transfers batch_transfers_tenant_id_to_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batch_transfers
    ADD CONSTRAINT batch_transfers_tenant_id_to_facility_id_fkey FOREIGN KEY (tenant_id, to_facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: batches batches_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: chart_of_accounts chart_of_accounts_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: chart_of_accounts chart_of_accounts_tenant_id_legal_entity_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_tenant_id_legal_entity_id_fkey FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES public.legal_entities(tenant_id, id);


--
-- Name: customers customers_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: document_sequences document_sequences_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.document_sequences
    ADD CONSTRAINT document_sequences_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: document_sequences document_sequences_tenant_id_legal_entity_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.document_sequences
    ADD CONSTRAINT document_sequences_tenant_id_legal_entity_id_fkey FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES public.legal_entities(tenant_id, id);


--
-- Name: egg_collection_lines egg_collection_lines_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_lines
    ADD CONSTRAINT egg_collection_lines_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: egg_collection_lines egg_collection_lines_tenant_id_grade_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_lines
    ADD CONSTRAINT egg_collection_lines_tenant_id_grade_id_fkey FOREIGN KEY (tenant_id, grade_id) REFERENCES public.egg_grades(tenant_id, id);


--
-- Name: egg_collection_lines egg_collection_lines_tenant_id_session_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_lines
    ADD CONSTRAINT egg_collection_lines_tenant_id_session_id_fkey FOREIGN KEY (tenant_id, session_id) REFERENCES public.egg_collection_sessions(tenant_id, id);


--
-- Name: egg_collection_sessions egg_collection_sessions_collected_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_sessions
    ADD CONSTRAINT egg_collection_sessions_collected_by_fkey FOREIGN KEY (collected_by) REFERENCES public.users(id);


--
-- Name: egg_collection_sessions egg_collection_sessions_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_sessions
    ADD CONSTRAINT egg_collection_sessions_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: egg_collection_sessions egg_collection_sessions_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_sessions
    ADD CONSTRAINT egg_collection_sessions_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: egg_collection_sessions egg_collection_sessions_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_collection_sessions
    ADD CONSTRAINT egg_collection_sessions_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: egg_grades egg_grades_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_grades
    ADD CONSTRAINT egg_grades_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: egg_grades egg_grades_tenant_id_inventory_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_grades
    ADD CONSTRAINT egg_grades_tenant_id_inventory_item_id_fkey FOREIGN KEY (tenant_id, inventory_item_id) REFERENCES public.inventory_items(tenant_id, id);


--
-- Name: egg_rejections egg_rejections_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_rejections
    ADD CONSTRAINT egg_rejections_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: egg_rejections egg_rejections_tenant_id_session_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_rejections
    ADD CONSTRAINT egg_rejections_tenant_id_session_id_fkey FOREIGN KEY (tenant_id, session_id) REFERENCES public.egg_collection_sessions(tenant_id, id);


--
-- Name: egg_sale_lines egg_sale_lines_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sale_lines
    ADD CONSTRAINT egg_sale_lines_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: egg_sale_lines egg_sale_lines_tenant_id_grade_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sale_lines
    ADD CONSTRAINT egg_sale_lines_tenant_id_grade_id_fkey FOREIGN KEY (tenant_id, grade_id) REFERENCES public.egg_grades(tenant_id, id);


--
-- Name: egg_sale_lines egg_sale_lines_tenant_id_sale_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sale_lines
    ADD CONSTRAINT egg_sale_lines_tenant_id_sale_id_fkey FOREIGN KEY (tenant_id, sale_id) REFERENCES public.egg_sales(tenant_id, id);


--
-- Name: egg_sales egg_sales_sold_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sales
    ADD CONSTRAINT egg_sales_sold_by_fkey FOREIGN KEY (sold_by) REFERENCES public.users(id);


--
-- Name: egg_sales egg_sales_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sales
    ADD CONSTRAINT egg_sales_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: egg_sales egg_sales_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_sales
    ADD CONSTRAINT egg_sales_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: egg_transfer_requests egg_transfer_requests_received_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_transfer_requests
    ADD CONSTRAINT egg_transfer_requests_received_by_fkey FOREIGN KEY (received_by) REFERENCES public.users(id);


--
-- Name: egg_transfer_requests egg_transfer_requests_requested_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_transfer_requests
    ADD CONSTRAINT egg_transfer_requests_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES public.users(id);


--
-- Name: egg_transfer_requests egg_transfer_requests_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_transfer_requests
    ADD CONSTRAINT egg_transfer_requests_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: egg_transfer_requests egg_transfer_requests_tenant_id_from_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_transfer_requests
    ADD CONSTRAINT egg_transfer_requests_tenant_id_from_facility_id_fkey FOREIGN KEY (tenant_id, from_facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: egg_transfer_requests egg_transfer_requests_tenant_id_grade_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_transfer_requests
    ADD CONSTRAINT egg_transfer_requests_tenant_id_grade_id_fkey FOREIGN KEY (tenant_id, grade_id) REFERENCES public.egg_grades(tenant_id, id);


--
-- Name: egg_transfer_requests egg_transfer_requests_tenant_id_to_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.egg_transfer_requests
    ADD CONSTRAINT egg_transfer_requests_tenant_id_to_facility_id_fkey FOREIGN KEY (tenant_id, to_facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: facilities facilities_tenant_id_farm_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.facilities
    ADD CONSTRAINT facilities_tenant_id_farm_id_fkey FOREIGN KEY (tenant_id, farm_id) REFERENCES public.farms(tenant_id, id);


--
-- Name: facilities facilities_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.facilities
    ADD CONSTRAINT facilities_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: farms farms_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.farms
    ADD CONSTRAINT farms_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: farms farms_tenant_id_legal_entity_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.farms
    ADD CONSTRAINT farms_tenant_id_legal_entity_id_fkey FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES public.legal_entities(tenant_id, id);


--
-- Name: feed_consumption feed_consumption_recorded_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_consumption
    ADD CONSTRAINT feed_consumption_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES public.users(id);


--
-- Name: feed_consumption feed_consumption_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_consumption
    ADD CONSTRAINT feed_consumption_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: feed_consumption feed_consumption_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_consumption
    ADD CONSTRAINT feed_consumption_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: feed_consumption feed_consumption_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_consumption
    ADD CONSTRAINT feed_consumption_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: feed_consumption feed_consumption_tenant_id_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_consumption
    ADD CONSTRAINT feed_consumption_tenant_id_item_id_fkey FOREIGN KEY (tenant_id, item_id) REFERENCES public.inventory_items(tenant_id, id);


--
-- Name: feed_issues feed_issues_issued_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_issued_by_fkey FOREIGN KEY (issued_by) REFERENCES public.users(id);


--
-- Name: feed_issues feed_issues_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: feed_issues feed_issues_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: feed_issues feed_issues_tenant_id_from_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_tenant_id_from_facility_id_fkey FOREIGN KEY (tenant_id, from_facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: feed_issues feed_issues_tenant_id_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_tenant_id_item_id_fkey FOREIGN KEY (tenant_id, item_id) REFERENCES public.inventory_items(tenant_id, id);


--
-- Name: feed_issues feed_issues_tenant_id_lot_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_tenant_id_lot_id_fkey FOREIGN KEY (tenant_id, lot_id) REFERENCES public.inventory_lots(tenant_id, id);


--
-- Name: feed_issues feed_issues_tenant_id_to_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.feed_issues
    ADD CONSTRAINT feed_issues_tenant_id_to_facility_id_fkey FOREIGN KEY (tenant_id, to_facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: fiscal_years fiscal_years_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.fiscal_years
    ADD CONSTRAINT fiscal_years_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: fiscal_years fiscal_years_tenant_id_legal_entity_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.fiscal_years
    ADD CONSTRAINT fiscal_years_tenant_id_legal_entity_id_fkey FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES public.legal_entities(tenant_id, id);


--
-- Name: goods_receipt_lines goods_receipt_lines_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipt_lines
    ADD CONSTRAINT goods_receipt_lines_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: goods_receipt_lines goods_receipt_lines_tenant_id_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipt_lines
    ADD CONSTRAINT goods_receipt_lines_tenant_id_item_id_fkey FOREIGN KEY (tenant_id, item_id) REFERENCES public.inventory_items(tenant_id, id);


--
-- Name: goods_receipt_lines goods_receipt_lines_tenant_id_lot_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipt_lines
    ADD CONSTRAINT goods_receipt_lines_tenant_id_lot_id_fkey FOREIGN KEY (tenant_id, lot_id) REFERENCES public.inventory_lots(tenant_id, id);


--
-- Name: goods_receipt_lines goods_receipt_lines_tenant_id_receipt_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipt_lines
    ADD CONSTRAINT goods_receipt_lines_tenant_id_receipt_id_fkey FOREIGN KEY (tenant_id, receipt_id) REFERENCES public.goods_receipts(tenant_id, id);


--
-- Name: goods_receipts goods_receipts_received_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipts
    ADD CONSTRAINT goods_receipts_received_by_fkey FOREIGN KEY (received_by) REFERENCES public.users(id);


--
-- Name: goods_receipts goods_receipts_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipts
    ADD CONSTRAINT goods_receipts_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: goods_receipts goods_receipts_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipts
    ADD CONSTRAINT goods_receipts_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: goods_receipts goods_receipts_tenant_id_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipts
    ADD CONSTRAINT goods_receipts_tenant_id_order_id_fkey FOREIGN KEY (tenant_id, order_id) REFERENCES public.purchase_orders(tenant_id, id);


--
-- Name: goods_receipts goods_receipts_tenant_id_supplier_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.goods_receipts
    ADD CONSTRAINT goods_receipts_tenant_id_supplier_id_fkey FOREIGN KEY (tenant_id, supplier_id) REFERENCES public.suppliers(tenant_id, id);


--
-- Name: health_events health_events_recorded_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.health_events
    ADD CONSTRAINT health_events_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES public.users(id);


--
-- Name: health_events health_events_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.health_events
    ADD CONSTRAINT health_events_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: health_events health_events_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.health_events
    ADD CONSTRAINT health_events_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: health_events health_events_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.health_events
    ADD CONSTRAINT health_events_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: inventory_categories inventory_categories_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_categories
    ADD CONSTRAINT inventory_categories_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: inventory_items inventory_items_tenant_id_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_items
    ADD CONSTRAINT inventory_items_tenant_id_category_id_fkey FOREIGN KEY (tenant_id, category_id) REFERENCES public.inventory_categories(tenant_id, id);


--
-- Name: inventory_items inventory_items_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_items
    ADD CONSTRAINT inventory_items_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: inventory_items inventory_items_tenant_id_unit_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_items
    ADD CONSTRAINT inventory_items_tenant_id_unit_id_fkey FOREIGN KEY (tenant_id, unit_id) REFERENCES public.units_of_measure(tenant_id, id);


--
-- Name: inventory_lots inventory_lots_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_lots
    ADD CONSTRAINT inventory_lots_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: inventory_lots inventory_lots_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_lots
    ADD CONSTRAINT inventory_lots_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: inventory_lots inventory_lots_tenant_id_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.inventory_lots
    ADD CONSTRAINT inventory_lots_tenant_id_item_id_fkey FOREIGN KEY (tenant_id, item_id) REFERENCES public.inventory_items(tenant_id, id);


--
-- Name: journal_entries journal_entries_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_entries
    ADD CONSTRAINT journal_entries_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: journal_entries journal_entries_posted_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_entries
    ADD CONSTRAINT journal_entries_posted_by_fkey FOREIGN KEY (posted_by) REFERENCES public.users(id);


--
-- Name: journal_entries journal_entries_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_entries
    ADD CONSTRAINT journal_entries_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: journal_entries journal_entries_tenant_id_legal_entity_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_entries
    ADD CONSTRAINT journal_entries_tenant_id_legal_entity_id_fkey FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES public.legal_entities(tenant_id, id);


--
-- Name: journal_entries journal_entries_tenant_id_period_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_entries
    ADD CONSTRAINT journal_entries_tenant_id_period_id_fkey FOREIGN KEY (tenant_id, period_id) REFERENCES public.accounting_periods(tenant_id, id);


--
-- Name: journal_lines journal_lines_tenant_id_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_lines
    ADD CONSTRAINT journal_lines_tenant_id_account_id_fkey FOREIGN KEY (tenant_id, account_id) REFERENCES public.chart_of_accounts(tenant_id, id);


--
-- Name: journal_lines journal_lines_tenant_id_entry_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_lines
    ADD CONSTRAINT journal_lines_tenant_id_entry_id_fkey FOREIGN KEY (tenant_id, entry_id) REFERENCES public.journal_entries(tenant_id, id);


--
-- Name: journal_lines journal_lines_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.journal_lines
    ADD CONSTRAINT journal_lines_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: legal_entities legal_entities_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.legal_entities
    ADD CONSTRAINT legal_entities_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: medicine_usage medicine_usage_administered_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicine_usage
    ADD CONSTRAINT medicine_usage_administered_by_fkey FOREIGN KEY (administered_by) REFERENCES public.users(id);


--
-- Name: medicine_usage medicine_usage_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicine_usage
    ADD CONSTRAINT medicine_usage_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: medicine_usage medicine_usage_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicine_usage
    ADD CONSTRAINT medicine_usage_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: medicine_usage medicine_usage_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicine_usage
    ADD CONSTRAINT medicine_usage_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: medicine_usage medicine_usage_tenant_id_medicine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicine_usage
    ADD CONSTRAINT medicine_usage_tenant_id_medicine_id_fkey FOREIGN KEY (tenant_id, medicine_id) REFERENCES public.medicines(tenant_id, id);


--
-- Name: medicines medicines_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicines
    ADD CONSTRAINT medicines_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: medicines medicines_tenant_id_inventory_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.medicines
    ADD CONSTRAINT medicines_tenant_id_inventory_item_id_fkey FOREIGN KEY (tenant_id, inventory_item_id) REFERENCES public.inventory_items(tenant_id, id);


--
-- Name: mortality_records mortality_records_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.mortality_records
    ADD CONSTRAINT mortality_records_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.users(id);


--
-- Name: mortality_records mortality_records_submitted_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.mortality_records
    ADD CONSTRAINT mortality_records_submitted_by_fkey FOREIGN KEY (submitted_by) REFERENCES public.users(id);


--
-- Name: mortality_records mortality_records_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.mortality_records
    ADD CONSTRAINT mortality_records_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: mortality_records mortality_records_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.mortality_records
    ADD CONSTRAINT mortality_records_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: mortality_records mortality_records_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.mortality_records
    ADD CONSTRAINT mortality_records_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: owner_dashboard_snapshot owner_dashboard_snapshot_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.owner_dashboard_snapshot
    ADD CONSTRAINT owner_dashboard_snapshot_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: payments payments_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: payments payments_tenant_id_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_tenant_id_bank_account_id_fkey FOREIGN KEY (tenant_id, bank_account_id) REFERENCES public.bank_accounts(tenant_id, id);


--
-- Name: payments payments_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: payments payments_tenant_id_legal_entity_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_tenant_id_legal_entity_id_fkey FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES public.legal_entities(tenant_id, id);


--
-- Name: purchase_order_lines purchase_order_lines_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.purchase_order_lines
    ADD CONSTRAINT purchase_order_lines_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: purchase_order_lines purchase_order_lines_tenant_id_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.purchase_order_lines
    ADD CONSTRAINT purchase_order_lines_tenant_id_item_id_fkey FOREIGN KEY (tenant_id, item_id) REFERENCES public.inventory_items(tenant_id, id);


--
-- Name: purchase_order_lines purchase_order_lines_tenant_id_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.purchase_order_lines
    ADD CONSTRAINT purchase_order_lines_tenant_id_order_id_fkey FOREIGN KEY (tenant_id, order_id) REFERENCES public.purchase_orders(tenant_id, id);


--
-- Name: purchase_orders purchase_orders_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: purchase_orders purchase_orders_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: purchase_orders purchase_orders_tenant_id_supplier_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_tenant_id_supplier_id_fkey FOREIGN KEY (tenant_id, supplier_id) REFERENCES public.suppliers(tenant_id, id);


--
-- Name: role_permissions role_permissions_permission_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT role_permissions_permission_id_fkey FOREIGN KEY (permission_id) REFERENCES public.permissions(id);


--
-- Name: role_permissions role_permissions_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT role_permissions_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.roles(id);


--
-- Name: roles roles_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: sessions sessions_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: sessions sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: stock_movements stock_movements_actor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.stock_movements
    ADD CONSTRAINT stock_movements_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.users(id);


--
-- Name: stock_movements stock_movements_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.stock_movements
    ADD CONSTRAINT stock_movements_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: stock_movements stock_movements_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.stock_movements
    ADD CONSTRAINT stock_movements_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: stock_movements stock_movements_tenant_id_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.stock_movements
    ADD CONSTRAINT stock_movements_tenant_id_item_id_fkey FOREIGN KEY (tenant_id, item_id) REFERENCES public.inventory_items(tenant_id, id);


--
-- Name: stock_movements stock_movements_tenant_id_lot_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.stock_movements
    ADD CONSTRAINT stock_movements_tenant_id_lot_id_fkey FOREIGN KEY (tenant_id, lot_id) REFERENCES public.inventory_lots(tenant_id, id);


--
-- Name: suppliers suppliers_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: tax_codes tax_codes_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.tax_codes
    ADD CONSTRAINT tax_codes_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: tenant_memberships tenant_memberships_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: tenant_memberships tenant_memberships_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: unit_conversions unit_conversions_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.unit_conversions
    ADD CONSTRAINT unit_conversions_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: unit_conversions unit_conversions_tenant_id_from_unit_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.unit_conversions
    ADD CONSTRAINT unit_conversions_tenant_id_from_unit_id_fkey FOREIGN KEY (tenant_id, from_unit_id) REFERENCES public.units_of_measure(tenant_id, id);


--
-- Name: unit_conversions unit_conversions_tenant_id_to_unit_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.unit_conversions
    ADD CONSTRAINT unit_conversions_tenant_id_to_unit_id_fkey FOREIGN KEY (tenant_id, to_unit_id) REFERENCES public.units_of_measure(tenant_id, id);


--
-- Name: units_of_measure units_of_measure_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.units_of_measure
    ADD CONSTRAINT units_of_measure_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: user_assignments user_assignments_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.user_assignments
    ADD CONSTRAINT user_assignments_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: user_assignments user_assignments_tenant_membership_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.user_assignments
    ADD CONSTRAINT user_assignments_tenant_membership_id_fkey FOREIGN KEY (tenant_membership_id) REFERENCES public.tenant_memberships(id);


--
-- Name: user_roles user_roles_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.roles(id);


--
-- Name: user_roles user_roles_tenant_membership_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_tenant_membership_id_fkey FOREIGN KEY (tenant_membership_id) REFERENCES public.tenant_memberships(id);


--
-- Name: vaccination_records vaccination_records_administered_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_records
    ADD CONSTRAINT vaccination_records_administered_by_fkey FOREIGN KEY (administered_by) REFERENCES public.users(id);


--
-- Name: vaccination_records vaccination_records_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_records
    ADD CONSTRAINT vaccination_records_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: vaccination_records vaccination_records_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_records
    ADD CONSTRAINT vaccination_records_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: vaccination_records vaccination_records_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_records
    ADD CONSTRAINT vaccination_records_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: vaccination_records vaccination_records_tenant_id_schedule_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_records
    ADD CONSTRAINT vaccination_records_tenant_id_schedule_id_fkey FOREIGN KEY (tenant_id, schedule_id) REFERENCES public.vaccination_schedules(tenant_id, id);


--
-- Name: vaccination_records vaccination_records_tenant_id_vaccine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_records
    ADD CONSTRAINT vaccination_records_tenant_id_vaccine_id_fkey FOREIGN KEY (tenant_id, vaccine_id) REFERENCES public.vaccines(tenant_id, id);


--
-- Name: vaccination_schedules vaccination_schedules_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_schedules
    ADD CONSTRAINT vaccination_schedules_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: vaccination_schedules vaccination_schedules_tenant_id_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_schedules
    ADD CONSTRAINT vaccination_schedules_tenant_id_batch_id_fkey FOREIGN KEY (tenant_id, batch_id) REFERENCES public.batches(tenant_id, id);


--
-- Name: vaccination_schedules vaccination_schedules_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_schedules
    ADD CONSTRAINT vaccination_schedules_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: vaccination_schedules vaccination_schedules_tenant_id_vaccine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccination_schedules
    ADD CONSTRAINT vaccination_schedules_tenant_id_vaccine_id_fkey FOREIGN KEY (tenant_id, vaccine_id) REFERENCES public.vaccines(tenant_id, id);


--
-- Name: vaccines vaccines_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.vaccines
    ADD CONSTRAINT vaccines_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: veterinarian_visits veterinarian_visits_recorded_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.veterinarian_visits
    ADD CONSTRAINT veterinarian_visits_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES public.users(id);


--
-- Name: veterinarian_visits veterinarian_visits_tenant_id_facility_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.veterinarian_visits
    ADD CONSTRAINT veterinarian_visits_tenant_id_facility_id_fkey FOREIGN KEY (tenant_id, facility_id) REFERENCES public.facilities(tenant_id, id);


--
-- Name: veterinarian_visits veterinarian_visits_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: farmops
--

ALTER TABLE ONLY public.veterinarian_visits
    ADD CONSTRAINT veterinarian_visits_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: accounting_periods; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.accounting_periods ENABLE ROW LEVEL SECURITY;

--
-- Name: audit_logs; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: bank_accounts; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.bank_accounts ENABLE ROW LEVEL SECURITY;

--
-- Name: batch_placements; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.batch_placements ENABLE ROW LEVEL SECURITY;

--
-- Name: batch_transfers; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.batch_transfers ENABLE ROW LEVEL SECURITY;

--
-- Name: batches; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.batches ENABLE ROW LEVEL SECURITY;

--
-- Name: chart_of_accounts; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.chart_of_accounts ENABLE ROW LEVEL SECURITY;

--
-- Name: customers; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;

--
-- Name: document_sequences; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.document_sequences ENABLE ROW LEVEL SECURITY;

--
-- Name: egg_collection_lines; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.egg_collection_lines ENABLE ROW LEVEL SECURITY;

--
-- Name: egg_collection_sessions; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.egg_collection_sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: egg_grades; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.egg_grades ENABLE ROW LEVEL SECURITY;

--
-- Name: egg_rejections; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.egg_rejections ENABLE ROW LEVEL SECURITY;

--
-- Name: egg_sale_lines; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.egg_sale_lines ENABLE ROW LEVEL SECURITY;

--
-- Name: egg_sales; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.egg_sales ENABLE ROW LEVEL SECURITY;

--
-- Name: egg_transfer_requests; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.egg_transfer_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: facilities; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.facilities ENABLE ROW LEVEL SECURITY;

--
-- Name: farms; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.farms ENABLE ROW LEVEL SECURITY;

--
-- Name: feed_consumption; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.feed_consumption ENABLE ROW LEVEL SECURITY;

--
-- Name: feed_issues; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.feed_issues ENABLE ROW LEVEL SECURITY;

--
-- Name: fiscal_years; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.fiscal_years ENABLE ROW LEVEL SECURITY;

--
-- Name: goods_receipt_lines; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.goods_receipt_lines ENABLE ROW LEVEL SECURITY;

--
-- Name: goods_receipts; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.goods_receipts ENABLE ROW LEVEL SECURITY;

--
-- Name: health_events; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.health_events ENABLE ROW LEVEL SECURITY;

--
-- Name: inventory_categories; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.inventory_categories ENABLE ROW LEVEL SECURITY;

--
-- Name: inventory_items; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.inventory_items ENABLE ROW LEVEL SECURITY;

--
-- Name: inventory_lots; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.inventory_lots ENABLE ROW LEVEL SECURITY;

--
-- Name: journal_entries; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.journal_entries ENABLE ROW LEVEL SECURITY;

--
-- Name: journal_lines; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.journal_lines ENABLE ROW LEVEL SECURITY;

--
-- Name: legal_entities; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.legal_entities ENABLE ROW LEVEL SECURITY;

--
-- Name: medicine_usage; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.medicine_usage ENABLE ROW LEVEL SECURITY;

--
-- Name: medicines; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.medicines ENABLE ROW LEVEL SECURITY;

--
-- Name: mortality_records; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.mortality_records ENABLE ROW LEVEL SECURITY;

--
-- Name: owner_dashboard_snapshot; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.owner_dashboard_snapshot ENABLE ROW LEVEL SECURITY;

--
-- Name: payments; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;

--
-- Name: purchase_order_lines; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.purchase_order_lines ENABLE ROW LEVEL SECURITY;

--
-- Name: purchase_orders; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.purchase_orders ENABLE ROW LEVEL SECURITY;

--
-- Name: roles; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.roles ENABLE ROW LEVEL SECURITY;

--
-- Name: sessions; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: stock_movements; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.stock_movements ENABLE ROW LEVEL SECURITY;

--
-- Name: suppliers; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.suppliers ENABLE ROW LEVEL SECURITY;

--
-- Name: tax_codes; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.tax_codes ENABLE ROW LEVEL SECURITY;

--
-- Name: accounting_periods tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.accounting_periods USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: audit_logs tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.audit_logs USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: bank_accounts tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.bank_accounts USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: batch_placements tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.batch_placements USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: batch_transfers tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.batch_transfers USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: batches tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.batches USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: chart_of_accounts tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.chart_of_accounts USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: customers tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.customers USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: document_sequences tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.document_sequences USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: egg_collection_lines tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.egg_collection_lines USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: egg_collection_sessions tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.egg_collection_sessions USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: egg_grades tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.egg_grades USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: egg_rejections tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.egg_rejections USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: egg_sale_lines tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.egg_sale_lines USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: egg_sales tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.egg_sales USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: egg_transfer_requests tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.egg_transfer_requests USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: facilities tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.facilities USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: farms tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.farms USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: feed_consumption tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.feed_consumption USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: feed_issues tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.feed_issues USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: fiscal_years tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.fiscal_years USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: goods_receipt_lines tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.goods_receipt_lines USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: goods_receipts tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.goods_receipts USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: health_events tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.health_events USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: inventory_categories tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.inventory_categories USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: inventory_items tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.inventory_items USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: inventory_lots tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.inventory_lots USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: journal_entries tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.journal_entries USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: journal_lines tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.journal_lines USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: legal_entities tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.legal_entities USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: medicine_usage tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.medicine_usage USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: medicines tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.medicines USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: mortality_records tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.mortality_records USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: owner_dashboard_snapshot tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.owner_dashboard_snapshot USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: payments tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.payments USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: purchase_order_lines tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.purchase_order_lines USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: purchase_orders tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.purchase_orders USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: roles tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.roles USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: sessions tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.sessions USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: stock_movements tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.stock_movements USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: suppliers tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.suppliers USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: tax_codes tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.tax_codes USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: tenant_memberships tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.tenant_memberships USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: tenants tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.tenants USING ((id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: unit_conversions tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.unit_conversions USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: units_of_measure tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.units_of_measure USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: user_assignments tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.user_assignments USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: vaccination_records tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.vaccination_records USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: vaccination_schedules tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.vaccination_schedules USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: vaccines tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.vaccines USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: veterinarian_visits tenant_isolation; Type: POLICY; Schema: public; Owner: farmops
--

CREATE POLICY tenant_isolation ON public.veterinarian_visits USING ((tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::uuid));


--
-- Name: tenant_memberships; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.tenant_memberships ENABLE ROW LEVEL SECURITY;

--
-- Name: tenants; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.tenants ENABLE ROW LEVEL SECURITY;

--
-- Name: unit_conversions; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.unit_conversions ENABLE ROW LEVEL SECURITY;

--
-- Name: units_of_measure; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.units_of_measure ENABLE ROW LEVEL SECURITY;

--
-- Name: user_assignments; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.user_assignments ENABLE ROW LEVEL SECURITY;

--
-- Name: vaccination_records; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.vaccination_records ENABLE ROW LEVEL SECURITY;

--
-- Name: vaccination_schedules; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.vaccination_schedules ENABLE ROW LEVEL SECURITY;

--
-- Name: vaccines; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.vaccines ENABLE ROW LEVEL SECURITY;

--
-- Name: veterinarian_visits; Type: ROW SECURITY; Schema: public; Owner: farmops
--

ALTER TABLE public.veterinarian_visits ENABLE ROW LEVEL SECURITY;

--
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: pg_database_owner
--

GRANT USAGE ON SCHEMA public TO farmops_app;


--
-- Name: TABLE accounting_periods; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.accounting_periods TO farmops_app;


--
-- Name: TABLE audit_logs; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.audit_logs TO farmops_app;


--
-- Name: TABLE bank_accounts; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.bank_accounts TO farmops_app;


--
-- Name: TABLE batch_placements; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.batch_placements TO farmops_app;


--
-- Name: TABLE batch_transfers; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.batch_transfers TO farmops_app;


--
-- Name: COLUMN batch_transfers.status; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(status) ON TABLE public.batch_transfers TO farmops_app;


--
-- Name: COLUMN batch_transfers.received_by; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(received_by) ON TABLE public.batch_transfers TO farmops_app;


--
-- Name: COLUMN batch_transfers.received_at; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(received_at) ON TABLE public.batch_transfers TO farmops_app;


--
-- Name: TABLE batches; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.batches TO farmops_app;


--
-- Name: COLUMN batches.status; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(status) ON TABLE public.batches TO farmops_app;


--
-- Name: COLUMN batches.closed_at; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(closed_at) ON TABLE public.batches TO farmops_app;


--
-- Name: TABLE chart_of_accounts; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.chart_of_accounts TO farmops_app;


--
-- Name: TABLE customers; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.customers TO farmops_app;


--
-- Name: TABLE document_sequences; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.document_sequences TO farmops_app;


--
-- Name: TABLE egg_collection_lines; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.egg_collection_lines TO farmops_app;


--
-- Name: TABLE egg_collection_sessions; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.egg_collection_sessions TO farmops_app;


--
-- Name: TABLE egg_grades; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.egg_grades TO farmops_app;


--
-- Name: TABLE egg_rejections; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.egg_rejections TO farmops_app;


--
-- Name: TABLE egg_sale_lines; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.egg_sale_lines TO farmops_app;


--
-- Name: TABLE egg_sales; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.egg_sales TO farmops_app;


--
-- Name: TABLE egg_transfer_requests; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.egg_transfer_requests TO farmops_app;


--
-- Name: COLUMN egg_transfer_requests.status; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(status) ON TABLE public.egg_transfer_requests TO farmops_app;


--
-- Name: COLUMN egg_transfer_requests.received_by; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(received_by) ON TABLE public.egg_transfer_requests TO farmops_app;


--
-- Name: COLUMN egg_transfer_requests.received_at; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(received_at) ON TABLE public.egg_transfer_requests TO farmops_app;


--
-- Name: TABLE facilities; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.facilities TO farmops_app;


--
-- Name: TABLE farms; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.farms TO farmops_app;


--
-- Name: TABLE feed_consumption; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.feed_consumption TO farmops_app;


--
-- Name: TABLE feed_issues; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.feed_issues TO farmops_app;


--
-- Name: TABLE fiscal_years; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.fiscal_years TO farmops_app;


--
-- Name: TABLE goods_receipt_lines; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.goods_receipt_lines TO farmops_app;


--
-- Name: TABLE goods_receipts; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.goods_receipts TO farmops_app;


--
-- Name: TABLE health_events; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.health_events TO farmops_app;


--
-- Name: TABLE inventory_categories; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.inventory_categories TO farmops_app;


--
-- Name: TABLE inventory_items; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.inventory_items TO farmops_app;


--
-- Name: TABLE inventory_lots; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.inventory_lots TO farmops_app;


--
-- Name: TABLE journal_entries; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.journal_entries TO farmops_app;


--
-- Name: COLUMN journal_entries.status; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(status) ON TABLE public.journal_entries TO farmops_app;


--
-- Name: COLUMN journal_entries.posted_by; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(posted_by) ON TABLE public.journal_entries TO farmops_app;


--
-- Name: COLUMN journal_entries.posted_at; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(posted_at) ON TABLE public.journal_entries TO farmops_app;


--
-- Name: TABLE journal_lines; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.journal_lines TO farmops_app;


--
-- Name: TABLE legal_entities; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.legal_entities TO farmops_app;


--
-- Name: TABLE medicine_usage; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.medicine_usage TO farmops_app;


--
-- Name: TABLE medicines; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.medicines TO farmops_app;


--
-- Name: TABLE mortality_records; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.mortality_records TO farmops_app;


--
-- Name: COLUMN mortality_records.status; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(status) ON TABLE public.mortality_records TO farmops_app;


--
-- Name: COLUMN mortality_records.reviewed_by; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(reviewed_by) ON TABLE public.mortality_records TO farmops_app;


--
-- Name: COLUMN mortality_records.reviewed_at; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(reviewed_at) ON TABLE public.mortality_records TO farmops_app;


--
-- Name: COLUMN mortality_records.review_reason; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(review_reason) ON TABLE public.mortality_records TO farmops_app;


--
-- Name: TABLE owner_dashboard_snapshot; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.owner_dashboard_snapshot TO farmops_app;


--
-- Name: TABLE payments; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.payments TO farmops_app;


--
-- Name: TABLE permissions; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.permissions TO farmops_app;


--
-- Name: TABLE purchase_order_lines; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.purchase_order_lines TO farmops_app;


--
-- Name: TABLE purchase_orders; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.purchase_orders TO farmops_app;


--
-- Name: COLUMN purchase_orders.status; Type: ACL; Schema: public; Owner: farmops
--

GRANT UPDATE(status) ON TABLE public.purchase_orders TO farmops_app;


--
-- Name: TABLE role_permissions; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.role_permissions TO farmops_app;


--
-- Name: TABLE roles; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.roles TO farmops_app;


--
-- Name: TABLE stock_movements; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.stock_movements TO farmops_app;


--
-- Name: TABLE suppliers; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.suppliers TO farmops_app;


--
-- Name: TABLE tax_codes; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.tax_codes TO farmops_app;


--
-- Name: TABLE tenant_memberships; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.tenant_memberships TO farmops_app;


--
-- Name: TABLE tenants; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.tenants TO farmops_app;


--
-- Name: TABLE unit_conversions; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.unit_conversions TO farmops_app;


--
-- Name: TABLE units_of_measure; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.units_of_measure TO farmops_app;


--
-- Name: TABLE user_assignments; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.user_assignments TO farmops_app;


--
-- Name: TABLE user_roles; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.user_roles TO farmops_app;


--
-- Name: TABLE users; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT ON TABLE public.users TO farmops_app;


--
-- Name: TABLE vaccination_records; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.vaccination_records TO farmops_app;


--
-- Name: TABLE vaccination_schedules; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.vaccination_schedules TO farmops_app;


--
-- Name: TABLE vaccines; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.vaccines TO farmops_app;


--
-- Name: TABLE veterinarian_visits; Type: ACL; Schema: public; Owner: farmops
--

GRANT SELECT,INSERT ON TABLE public.veterinarian_visits TO farmops_app;


--
-- PostgreSQL database dump complete
--

\unrestrict 1VD4RHj1Vo6Wcq2WjrbLN5yVrhFaq9qsHmgOcKFxlKxgyFICsxBD9Ynt6PvkMKo

