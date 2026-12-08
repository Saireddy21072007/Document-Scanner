# FinFlow AI

Financial document intelligence for accounting teams: upload invoices, extract fields with evidence, check the arithmetic, flag duplicates and risk, have a person review and approve, then export.

> **Status: feature-complete for a paid pilot, not yet deployed.** The vertical slice runs end to end locally (SQLite) and on the full Docker stack (Postgres, Redis, workers, S3 storage) with fictional data. See [PROJECT_STATUS.md](PROJECT_STATUS.md) for exactly what is verified and what is not.

**What it does not do:** it never initiates payments, never exports anything a person has not approved, and holds no security certifications.

## Repository layout

```
backend/         FastAPI app, SQLAlchemy models, Alembic migrations, AI pipeline, tests
frontend/        Next.js 16 app (marketing site + product UI)
scripts/         synthetic invoice generator, evaluation, dev seed, backup, test runner
datasets/        fictional data and evaluation reports (see datasets/README.md)
docs/            requirements, architecture, database, security, plan, backlog
infrastructure/  nginx template (see infrastructure/README.md)
```

## Quick start (Windows, PowerShell)

Requirements: Python 3.12+, Node 20+ (verified with Python 3.12.10, Node 22.18). No Docker, Postgres or Redis needed for local development: the defaults use SQLite, local file storage, in-process processing and the bundled RapidOCR engine.

**Easiest:** double-click `run.bat` in the repository root. The first run creates the Python environment, installs packages, migrates the database and seeds demo data (a few minutes). It then starts the API and web app in two windows and opens http://localhost:3000. Close those two windows to stop. `run.bat setup` installs without starting anything.

The manual steps it automates:

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\python -m pip install -r requirements.lock
.\.venv\Scripts\python -m alembic upgrade head
cd ..
```

Create demo data (fictional organisation, users and 12 synthetic invoices by default; `--documents N` for more). Development only; it refuses to run in other environments:

```powershell
backend\.venv\Scripts\python scripts\seed_database.py
```

The generated demo logins (`owner@`, `reviewer@`, `auditor@demo.example.com`) and their password are written to `backend/.seed-credentials`, which is git-ignored. Open that file to sign in.

Run the API and the web app in two terminals:

```powershell
backend\.venv\Scripts\python -m uvicorn app.main:app --app-dir backend --reload --port 8000
```

```powershell
npm --prefix frontend install; npm --prefix frontend run dev
```

Open http://localhost:3000. API docs: http://127.0.0.1:8000/docs.

Configuration: copy `.env.example` to `.env` (repo root) or `backend/.env` to override defaults. Every setting is documented there.

On macOS/Linux the same steps are available as `make setup migrate seed api web`.

## Full stack with Docker

Runs the production-style setup: Postgres, Redis, background workers, S3-compatible storage, an email catcher and an nginx edge proxy.

```powershell
docker compose up -d --build
```

Open http://localhost:3000 and create an account; emails the app sends (password reset, invitations) appear at http://localhost:8025. Ports, settings and production notes: [infrastructure/README.md](infrastructure/README.md).

## Selling it: plans and payments

New organizations get a 14-day trial; paid plans are billed through Razorpay (India: UPI AutoPay, cards, e-mandate) and/or Stripe (international cards). Setup, prices and limits: [docs/BILLING.md](docs/BILLING.md).

## Security features

- Two-factor login with any authenticator app: **Settings → Your account → Set up two-factor login**.
- Password reset and invitation emails over SMTP (`SMTP_*` settings in `.env.example`).
- Rate limits shared across API processes when `RATE_LIMIT_BACKEND=redis`.
- Organizations can require two-factor login for all members; admins can reset a member's 2FA.
- Virus scanning of every upload with ClamAV (`AV_SCANNER=clamav`; on in Docker, required in production).
- Audit log and approvals cannot be edited or deleted, even directly in PostgreSQL.

## Tests

```powershell
cd backend; .\.venv\Scripts\python -m pytest -q; cd ..
```

```powershell
cd frontend; npx tsc --noEmit; npm run lint; npm run build; cd ..
```

## Extraction evaluation

```powershell
backend\.venv\Scripts\python scripts\generate_invoices.py --out datasets\synthetic\test --count 80 --seed 2026 --scan-rate 0.35
```

```powershell
backend\.venv\Scripts\python scripts\evaluate_extraction.py --data datasets\synthetic\test --report datasets\evaluation\report.json
```

Results and their limits are in [PROJECT_STATUS.md](PROJECT_STATUS.md#extraction-evaluation).

## AI extraction

Set `ANTHROPIC_API_KEY` and FinFlow reads unfamiliar invoice layouts with Claude: a fast, low-cost model first (Claude Haiku 5.5), and a stronger one (Claude Opus 5.5) only when fields are missing or totals don't add up. Every value is checked against the document before it is kept. Scanned pages are sent as images too. Each organization can turn this off in Settings. Tested with mocked responses only; it needs a live evaluation with your key.

## Accounting software

Approved invoices export to CSV, Excel, Tally XML (purchase vouchers), and QuickBooks Online / Xero bill-import CSVs (Reports & exports). Direct sync is not built yet.

## Documentation

- [Product requirements](docs/PRODUCT_REQUIREMENTS.md)
- [Architecture & ADRs](docs/ARCHITECTURE.md)
- [Database design](docs/DATABASE_DESIGN.md)
- [Security](docs/SECURITY.md)
- [Implementation plan](docs/IMPLEMENTATION_PLAN.md)
- [Task backlog](docs/TASK_BACKLOG.md)
- [Project status](PROJECT_STATUS.md)
