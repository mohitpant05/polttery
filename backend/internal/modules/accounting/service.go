package accounting

import (
	"context"
	"errors"
	"strings"
	"time"

	"connectrpc.com/connect"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/platform/audit"
	"farmops/internal/platform/auth"
	"farmops/internal/platform/database"
	"farmops/internal/platform/observability/logging"
	"farmops/internal/platform/observability/recovery"
)

const (
	PermAccountingView  = "accounting.view"
	PermAccountingPost  = "accounting.post"
)

var accountTypes = map[string]bool{
	"asset": true, "liability": true, "equity": true,
	"income": true, "expense": true, "cogs": true,
}

type Service struct {
	db  database.TxBeginner
	log logging.Logger
}

var _ farmv1connect.AccountingServiceHandler = (*Service)(nil)

func NewService(db database.TxBeginner, log logging.Logger) *Service {
	return &Service{db: db, log: log.WithScope("accounting")}
}

func authorize(ctx context.Context, perm string) (*auth.Principal, error) {
	p, ok := auth.PrincipalFrom(ctx)
	if !ok {
		return nil, connect.NewError(connect.CodeUnauthenticated, errors.New("authentication required"))
	}
	if !p.Has(perm) {
		return nil, connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
	}
	return p, nil
}

func (s *Service) fail(ctx context.Context, p *auth.Principal, op string, err error) error {
	var ce *connect.Error
	if errors.As(err, &ce) { return ce }
	s.log.Error(op+" failed", "error", err, "tenant_id", p.TenantID.String(), "correlation_id", recovery.CorrelationID(ctx))
	return connect.NewError(connect.CodeInternal, errors.New("internal error"))
}

func invalid(msg string) error  { return connect.NewError(connect.CodeInvalidArgument, errors.New(msg)) }
func notFound(msg string) error { return connect.NewError(connect.CodeNotFound, errors.New(msg)) }
func failedPrecondition(msg string) error { return connect.NewError(connect.CodeFailedPrecondition, errors.New(msg)) }

func parseUUID(raw, field string) (uuid.UUID, error) {
	id, err := uuid.Parse(raw)
	if err != nil { return uuid.Nil, invalid(field + " must be a valid id") }
	return id, nil
}

// --- Chart of Accounts -------------------------------------------------------

func (s *Service) ListAccounts(ctx context.Context, req *connect.Request[farmv1.ListAccountsRequest]) (*connect.Response[farmv1.ListAccountsResponse], error) {
	p, err := authorize(ctx, PermAccountingView)
	if err != nil { return nil, err }
	out := &farmv1.ListAccountsResponse{Accounts: []*farmv1.Account{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		leID := req.Msg.GetLegalEntityId()
		rows, err := tx.Query(ctx, `
			SELECT id, code, name, account_type, parent_id, is_active FROM chart_of_accounts
			WHERE tenant_id = $1 AND ($2::text = '' OR legal_entity_id = $2::uuid)
			ORDER BY code`, p.TenantID, leID)
		if err != nil { return err }
		defer rows.Close()
		for rows.Next() {
			var a farmv1.Account
			var parentID *string
			if err := rows.Scan(&a.Id, &a.Code, &a.Name, &a.AccountType, &parentID, &a.IsActive); err != nil { return err }
			if parentID != nil { a.ParentId = *parentID }
			out.Accounts = append(out.Accounts, &a)
		}
		return rows.Err()
	})
	if err != nil { return nil, s.fail(ctx, p, "list accounts", err) }
	return connect.NewResponse(out), nil
}

func (s *Service) CreateAccount(ctx context.Context, req *connect.Request[farmv1.CreateAccountRequest]) (*connect.Response[farmv1.CreateAccountResponse], error) {
	p, err := authorize(ctx, PermAccountingPost)
	if err != nil { return nil, err }
	leID, err := parseUUID(req.Msg.GetLegalEntityId(), "legal_entity_id")
	if err != nil { return nil, err }
	code := strings.TrimSpace(req.Msg.GetCode())
	if code == "" { return nil, invalid("code is required") }
	name := strings.TrimSpace(req.Msg.GetName())
	if name == "" { return nil, invalid("name is required") }
	acctType := req.Msg.GetAccountType()
	if !accountTypes[acctType] { return nil, invalid("invalid account_type") }

	var acct farmv1.Account
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		var parentArg *uuid.UUID
		if req.Msg.GetParentId() != "" {
			pid, err := parseUUID(req.Msg.GetParentId(), "parent_id")
			if err != nil { return err }
			parentArg = &pid
		}
		err := tx.QueryRow(ctx, `
			INSERT INTO chart_of_accounts (tenant_id, legal_entity_id, code, name, account_type, parent_id)
			VALUES ($1, $2, $3, $4, $5, $6) RETURNING id, code, name, account_type, is_active`,
			p.TenantID, leID, code, name, acctType, parentArg).
			Scan(&acct.Id, &acct.Code, &acct.Name, &acct.AccountType, &acct.IsActive)
		if err != nil {
			var pgErr *pgconn.PgError
			if errors.As(err, &pgErr) && pgErr.Code == "23505" {
				return connect.NewError(connect.CodeAlreadyExists, errors.New("account code already exists"))
			}
			return err
		}
		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "accounting.account_created",
			Metadata: map[string]any{"account_id": acct.Id, "code": code},
		})
	})
	if err != nil { return nil, s.fail(ctx, p, "create account", err) }
	return connect.NewResponse(&farmv1.CreateAccountResponse{Account: &acct}), nil
}

// --- Journal Entries ---------------------------------------------------------

func (s *Service) CreateJournalEntry(ctx context.Context, req *connect.Request[farmv1.CreateJournalEntryRequest]) (*connect.Response[farmv1.CreateJournalEntryResponse], error) {
	p, err := authorize(ctx, PermAccountingPost)
	if err != nil { return nil, err }
	leID, err := parseUUID(req.Msg.GetLegalEntityId(), "legal_entity_id")
	if err != nil { return nil, err }
	periodID, err := parseUUID(req.Msg.GetPeriodId(), "period_id")
	if err != nil { return nil, err }
	desc := strings.TrimSpace(req.Msg.GetDescription())
	if desc == "" { return nil, invalid("description is required") }
	if len(req.Msg.GetLines()) < 2 { return nil, invalid("at least two journal lines required") }
	idempotencyKey := strings.TrimSpace(req.Msg.GetIdempotencyKey())

	var entryID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		// Verify period is not closed
		var isClosed bool
		err := tx.QueryRow(ctx, `SELECT is_closed FROM accounting_periods WHERE id = $1 AND tenant_id = $2`,
			periodID, p.TenantID).Scan(&isClosed)
		if errors.Is(err, pgx.ErrNoRows) { return notFound("period not found") }
		if err != nil { return err }
		if isClosed { return failedPrecondition("period is closed") }

		var ikeyArg *string
		if idempotencyKey != "" { ikeyArg = &idempotencyKey }
		err = tx.QueryRow(ctx, `
			INSERT INTO journal_entries (tenant_id, legal_entity_id, period_id, entry_date, description, created_by, idempotency_key)
			VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING id`,
			p.TenantID, leID, periodID, req.Msg.GetEntryDate(), desc, p.UserID, ikeyArg).Scan(&entryID)
		if err != nil {
			var pgErr *pgconn.PgError
			if errors.As(err, &pgErr) && pgErr.Code == "23505" && strings.Contains(pgErr.ConstraintName, "idempotency") {
				return connect.NewError(connect.CodeAlreadyExists, errors.New("duplicate idempotency key"))
			}
			return err
		}

		for _, l := range req.Msg.GetLines() {
			acctID, err := parseUUID(l.GetAccountId(), "account_id")
			if err != nil { return err }
			lineDesc := strings.TrimSpace(l.GetDescription())
			var lineDescArg *string
			if lineDesc != "" { lineDescArg = &lineDesc }
			debit := l.GetDebit()
			if debit == "" { debit = "0" }
			credit := l.GetCredit()
			if credit == "" { credit = "0" }
			if _, err := tx.Exec(ctx, `
				INSERT INTO journal_lines (tenant_id, entry_id, account_id, description, debit, credit)
				VALUES ($1, $2, $3, $4, $5::numeric, $6::numeric)`,
				p.TenantID, entryID, acctID, lineDescArg, debit, credit); err != nil {
				return err
			}
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "accounting.journal_created",
			Metadata: map[string]any{"entry_id": entryID.String()},
		})
	})
	if err != nil { return nil, s.fail(ctx, p, "create journal entry", err) }
	return connect.NewResponse(&farmv1.CreateJournalEntryResponse{Id: entryID.String()}), nil
}

func (s *Service) PostJournalEntry(ctx context.Context, req *connect.Request[farmv1.PostJournalEntryRequest]) (*connect.Response[farmv1.PostJournalEntryResponse], error) {
	p, err := authorize(ctx, PermAccountingPost)
	if err != nil { return nil, err }
	entryID, err := parseUUID(req.Msg.GetId(), "id")
	if err != nil { return nil, err }

	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		var status string
		err := tx.QueryRow(ctx, `SELECT status FROM journal_entries WHERE id = $1 AND tenant_id = $2 FOR UPDATE`,
			entryID, p.TenantID).Scan(&status)
		if errors.Is(err, pgx.ErrNoRows) { return notFound("journal entry not found") }
		if err != nil { return err }
		if status != "draft" { return failedPrecondition("only draft entries can be posted") }

		// Verify debits = credits. Compared as NUMERIC in SQL, not as text in Go:
		// SUM(debit)::text and SUM(credit)::text can render at different
		// decimal scales (e.g. "100" vs "100.00") for numerically equal
		// totals, which would make a string comparison wrongly reject a
		// balanced entry.
		var totalDebit, totalCredit string
		var balanced bool
		err = tx.QueryRow(ctx, `
			SELECT COALESCE(SUM(debit), 0)::text, COALESCE(SUM(credit), 0)::text,
			       COALESCE(SUM(debit), 0) = COALESCE(SUM(credit), 0)
			FROM journal_lines WHERE tenant_id = $1 AND entry_id = $2`,
			p.TenantID, entryID).Scan(&totalDebit, &totalCredit, &balanced)
		if err != nil { return err }
		if !balanced { return failedPrecondition("journal entry does not balance: debits=" + totalDebit + " credits=" + totalCredit) }
		if totalDebit == "0" { return failedPrecondition("journal entry has no amounts") }

		now := time.Now().UTC()
		if _, err := tx.Exec(ctx, `
			UPDATE journal_entries SET status = 'posted', posted_by = $1, posted_at = $2
			WHERE id = $3 AND tenant_id = $4`,
			p.UserID, now, entryID, p.TenantID); err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "accounting.journal_posted",
			Metadata: map[string]any{"entry_id": entryID.String()},
		})
	})
	if err != nil { return nil, s.fail(ctx, p, "post journal entry", err) }
	return connect.NewResponse(&farmv1.PostJournalEntryResponse{}), nil
}

func (s *Service) ListJournalEntries(ctx context.Context, req *connect.Request[farmv1.ListJournalEntriesRequest]) (*connect.Response[farmv1.ListJournalEntriesResponse], error) {
	p, err := authorize(ctx, PermAccountingView)
	if err != nil { return nil, err }
	out := &farmv1.ListJournalEntriesResponse{Entries: []*farmv1.JournalEntry{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		leID := req.Msg.GetLegalEntityId()
		periodID := req.Msg.GetPeriodId()
		statusFilter := req.Msg.GetStatus()
		rows, err := tx.Query(ctx, `
			SELECT je.id, je.legal_entity_id, je.period_id, je.entry_date, je.description,
			       je.status, je.source_type, je.source_id, up.display_name, je.posted_at,
			       uc.display_name, je.created_at
			FROM journal_entries je
			LEFT JOIN users up ON up.id = je.posted_by
			JOIN users uc ON uc.id = je.created_by
			WHERE je.tenant_id = $1
			  AND ($2::text = '' OR je.legal_entity_id = $2::uuid)
			  AND ($3::text = '' OR je.period_id = $3::uuid)
			  AND ($4::text = '' OR je.status = $4)
			ORDER BY je.entry_date DESC, je.created_at DESC LIMIT 200`,
			p.TenantID, leID, periodID, statusFilter)
		if err != nil { return err }
		defer rows.Close()
		for rows.Next() {
			var e farmv1.JournalEntry
			var srcType, srcID, posterName *string
			var postedAt *time.Time
			var entryDate time.Time
			var createdAt time.Time
			if err := rows.Scan(&e.Id, &e.LegalEntityId, &e.PeriodId, &entryDate, &e.Description,
				&e.Status, &srcType, &srcID, &posterName, &postedAt,
				&e.CreatedByName, &createdAt); err != nil { return err }
			e.EntryDate = entryDate.Format("2006-01-02")
			e.CreatedAt = createdAt.Format(time.RFC3339)
			if srcType != nil { e.SourceType = *srcType }
			if srcID != nil { e.SourceId = *srcID }
			if posterName != nil { e.PostedByName = *posterName }
			if postedAt != nil { e.PostedAt = postedAt.Format(time.RFC3339) }
			e.Lines = []*farmv1.JournalLine{}
			out.Entries = append(out.Entries, &e)
		}
		if err := rows.Err(); err != nil { return err }

		for _, e := range out.Entries {
			lrows, err := tx.Query(ctx, `
				SELECT jl.account_id, coa.name, jl.description, jl.debit::text, jl.credit::text
				FROM journal_lines jl
				JOIN chart_of_accounts coa ON coa.id = jl.account_id AND coa.tenant_id = jl.tenant_id
				WHERE jl.tenant_id = $1 AND jl.entry_id = $2
				ORDER BY jl.created_at`, p.TenantID, e.Id)
			if err != nil { return err }
			for lrows.Next() {
				var l farmv1.JournalLine
				var desc *string
				if err := lrows.Scan(&l.AccountId, &l.AccountName, &desc, &l.Debit, &l.Credit); err != nil {
					lrows.Close(); return err
				}
				if desc != nil { l.Description = *desc }
				e.Lines = append(e.Lines, &l)
			}
			lrows.Close()
			if err := lrows.Err(); err != nil { return err }
		}
		return nil
	})
	if err != nil { return nil, s.fail(ctx, p, "list journal entries", err) }
	return connect.NewResponse(out), nil
}

// --- Trial Balance -----------------------------------------------------------

func (s *Service) GetTrialBalance(ctx context.Context, req *connect.Request[farmv1.GetTrialBalanceRequest]) (*connect.Response[farmv1.GetTrialBalanceResponse], error) {
	p, err := authorize(ctx, PermAccountingView)
	if err != nil { return nil, err }
	out := &farmv1.GetTrialBalanceResponse{Rows: []*farmv1.TrialBalanceRow{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		leID := req.Msg.GetLegalEntityId()
		periodID := req.Msg.GetPeriodId()
		rows, err := tx.Query(ctx, `
			SELECT coa.id, coa.code, coa.name, coa.account_type,
			       COALESCE(SUM(jl.debit), 0)::text, COALESCE(SUM(jl.credit), 0)::text
			FROM chart_of_accounts coa
			LEFT JOIN journal_lines jl ON jl.account_id = coa.id AND jl.tenant_id = coa.tenant_id
			LEFT JOIN journal_entries je ON je.id = jl.entry_id AND je.tenant_id = jl.tenant_id AND je.status = 'posted'
			  AND ($3::text = '' OR je.period_id = $3::uuid)
			WHERE coa.tenant_id = $1
			  AND ($2::text = '' OR coa.legal_entity_id = $2::uuid)
			GROUP BY coa.id, coa.code, coa.name, coa.account_type
			HAVING COALESCE(SUM(jl.debit), 0) <> 0 OR COALESCE(SUM(jl.credit), 0) <> 0
			ORDER BY coa.code`,
			p.TenantID, leID, periodID)
		if err != nil { return err }
		defer rows.Close()
		for rows.Next() {
			var r farmv1.TrialBalanceRow
			if err := rows.Scan(&r.AccountId, &r.AccountCode, &r.AccountName, &r.AccountType, &r.Debit, &r.Credit); err != nil { return err }
			out.Rows = append(out.Rows, &r)
		}
		if err := rows.Err(); err != nil { return err }

		return tx.QueryRow(ctx, `
			SELECT COALESCE(SUM(jl.debit), 0)::text, COALESCE(SUM(jl.credit), 0)::text
			FROM chart_of_accounts coa
			JOIN journal_lines jl ON jl.account_id = coa.id AND jl.tenant_id = coa.tenant_id
			JOIN journal_entries je ON je.id = jl.entry_id AND je.tenant_id = jl.tenant_id AND je.status = 'posted'
			  AND ($3::text = '' OR je.period_id = $3::uuid)
			WHERE coa.tenant_id = $1
			  AND ($2::text = '' OR coa.legal_entity_id = $2::uuid)`,
			p.TenantID, leID, periodID).Scan(&out.TotalDebit, &out.TotalCredit)
	})
	if err != nil { return nil, s.fail(ctx, p, "get trial balance", err) }
	return connect.NewResponse(out), nil
}

// --- Fiscal Years & Periods --------------------------------------------------

func (s *Service) ListFiscalYears(ctx context.Context, req *connect.Request[farmv1.ListFiscalYearsRequest]) (*connect.Response[farmv1.ListFiscalYearsResponse], error) {
	p, err := authorize(ctx, PermAccountingView)
	if err != nil { return nil, err }
	out := &farmv1.ListFiscalYearsResponse{Years: []*farmv1.FiscalYear{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		leID := req.Msg.GetLegalEntityId()
		rows, err := tx.Query(ctx, `
			SELECT id, legal_entity_id, name, start_date, end_date, is_closed FROM fiscal_years
			WHERE tenant_id = $1 AND ($2::text = '' OR legal_entity_id = $2::uuid) ORDER BY start_date`,
			p.TenantID, leID)
		if err != nil { return err }
		defer rows.Close()
		for rows.Next() {
			var fy farmv1.FiscalYear
			var sd, ed time.Time
			if err := rows.Scan(&fy.Id, &fy.LegalEntityId, &fy.Name, &sd, &ed, &fy.IsClosed); err != nil { return err }
			fy.StartDate = sd.Format("2006-01-02")
			fy.EndDate = ed.Format("2006-01-02")
			out.Years = append(out.Years, &fy)
		}
		return rows.Err()
	})
	if err != nil { return nil, s.fail(ctx, p, "list fiscal years", err) }
	return connect.NewResponse(out), nil
}

func (s *Service) ListAccountingPeriods(ctx context.Context, req *connect.Request[farmv1.ListAccountingPeriodsRequest]) (*connect.Response[farmv1.ListAccountingPeriodsResponse], error) {
	p, err := authorize(ctx, PermAccountingView)
	if err != nil { return nil, err }
	out := &farmv1.ListAccountingPeriodsResponse{Periods: []*farmv1.AccountingPeriod{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		fyID := req.Msg.GetFiscalYearId()
		rows, err := tx.Query(ctx, `
			SELECT id, fiscal_year_id, name, start_date, end_date, is_closed FROM accounting_periods
			WHERE tenant_id = $1 AND ($2::text = '' OR fiscal_year_id = $2::uuid) ORDER BY start_date`,
			p.TenantID, fyID)
		if err != nil { return err }
		defer rows.Close()
		for rows.Next() {
			var ap farmv1.AccountingPeriod
			var sd, ed time.Time
			if err := rows.Scan(&ap.Id, &ap.FiscalYearId, &ap.Name, &sd, &ed, &ap.IsClosed); err != nil { return err }
			ap.StartDate = sd.Format("2006-01-02")
			ap.EndDate = ed.Format("2006-01-02")
			out.Periods = append(out.Periods, &ap)
		}
		return rows.Err()
	})
	if err != nil { return nil, s.fail(ctx, p, "list accounting periods", err) }
	return connect.NewResponse(out), nil
}

func (s *Service) CreateFiscalYear(ctx context.Context, req *connect.Request[farmv1.CreateFiscalYearRequest]) (*connect.Response[farmv1.CreateFiscalYearResponse], error) {
	p, err := authorize(ctx, PermAccountingPost)
	if err != nil { return nil, err }
	leID, err := parseUUID(req.Msg.GetLegalEntityId(), "legal_entity_id")
	if err != nil { return nil, err }
	name := strings.TrimSpace(req.Msg.GetName())
	if name == "" { return nil, invalid("name is required") }
	var fy farmv1.FiscalYear
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		var sd, ed time.Time
		err := tx.QueryRow(ctx, `
			INSERT INTO fiscal_years (tenant_id, legal_entity_id, name, start_date, end_date)
			VALUES ($1, $2, $3, $4::date, $5::date) RETURNING id, legal_entity_id, name, start_date, end_date, is_closed`,
			p.TenantID, leID, name, req.Msg.GetStartDate(), req.Msg.GetEndDate()).
			Scan(&fy.Id, &fy.LegalEntityId, &fy.Name, &sd, &ed, &fy.IsClosed)
		if err != nil { return err }
		fy.StartDate = sd.Format("2006-01-02")
		fy.EndDate = ed.Format("2006-01-02")
		return nil
	})
	if err != nil { return nil, s.fail(ctx, p, "create fiscal year", err) }
	return connect.NewResponse(&farmv1.CreateFiscalYearResponse{Year: &fy}), nil
}

func (s *Service) CreateAccountingPeriod(ctx context.Context, req *connect.Request[farmv1.CreateAccountingPeriodRequest]) (*connect.Response[farmv1.CreateAccountingPeriodResponse], error) {
	p, err := authorize(ctx, PermAccountingPost)
	if err != nil { return nil, err }
	fyID, err := parseUUID(req.Msg.GetFiscalYearId(), "fiscal_year_id")
	if err != nil { return nil, err }
	name := strings.TrimSpace(req.Msg.GetName())
	if name == "" { return nil, invalid("name is required") }
	var ap farmv1.AccountingPeriod
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		var sd, ed time.Time
		err := tx.QueryRow(ctx, `
			INSERT INTO accounting_periods (tenant_id, fiscal_year_id, name, start_date, end_date)
			VALUES ($1, $2, $3, $4::date, $5::date) RETURNING id, fiscal_year_id, name, start_date, end_date, is_closed`,
			p.TenantID, fyID, name, req.Msg.GetStartDate(), req.Msg.GetEndDate()).
			Scan(&ap.Id, &ap.FiscalYearId, &ap.Name, &sd, &ed, &ap.IsClosed)
		if err != nil { return err }
		ap.StartDate = sd.Format("2006-01-02")
		ap.EndDate = ed.Format("2006-01-02")
		return nil
	})
	if err != nil { return nil, s.fail(ctx, p, "create accounting period", err) }
	return connect.NewResponse(&farmv1.CreateAccountingPeriodResponse{Period: &ap}), nil
}
