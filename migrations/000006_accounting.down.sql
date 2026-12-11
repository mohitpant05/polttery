BEGIN;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS bank_accounts;
DROP TABLE IF EXISTS document_sequences;
DROP TABLE IF EXISTS tax_codes;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS journal_lines;
DROP TABLE IF EXISTS journal_entries;
DROP TABLE IF EXISTS chart_of_accounts;
DROP TABLE IF EXISTS accounting_periods;
DROP TABLE IF EXISTS fiscal_years;
DELETE FROM role_permissions WHERE permission_id IN (
    SELECT id FROM permissions WHERE code IN ('accounting.view','accounting.post','accounting.reverse','accounting.close_period','reports.view','users.manage','roles.manage')
);
DELETE FROM permissions WHERE code IN ('accounting.view','accounting.post','accounting.reverse','accounting.close_period','reports.view','users.manage','roles.manage');
COMMIT;
