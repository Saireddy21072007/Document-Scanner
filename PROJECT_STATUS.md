# FinFlow AI — Project Status

_Last updated: 2026-12-06_

**Summary:** the product is feature-complete for a **paid pilot**: trial and subscriptions with Razorpay/Stripe, plan limits, AI extraction for unfamiliar layouts, GST checks, Tally/QuickBooks/Xero exports, virus scanning, enforced two-factor login and a tamper-proof audit trail. Everything runs on the production-style Docker stack with fictional data. It is **not deployed**, has **not** taken a real payment, and has **not** been measured on real customer invoices. Those three things, plus legal review, stand between this and selling at scale (see "Before you charge customers").

## Test results (run on 2026-12-06)

| Check | Result |
|---|---|
| Backend `pytest` | **121 passed** (2 expected warnings) |
| Frontend `tsc --noEmit` / `npm run lint` / `npm run build` | pass / 0 problems / pass (28 routes) |
| Alembic on SQLite | upgrade head: pass |
| Alembic on Postgres 17 (Docker) | upgrade head, downgrade two revisions, upgrade again: pass |
| Docker stack (Postgres, Redis, SeaweedFS, ClamAV, Mailpit, API, worker, web, nginx) | all services healthy |
| Playwright / automated browser E2E | **none exist** (Docker E2E is a scripted API run plus manual browser checks) |

## Docker end-to-end check (2026-12-06)

- `/api/health/ready`: database ok, **antivirus ok**.
- New organization starts a 14-day trial: 0 of 50 documents, 1 of 3 users, 0 of 5 clients.
- Clean invoice uploaded, scanned, processed by the Celery worker, total correct, approved, exported as **Tally XML**; usage counter went up.
- Real ClamAV (official image) flagged the EICAR test file through FinFlow's scanner (`Eicar-Test-Signature`) and passed a clean file. Finding: EICAR text appended to the end of a JPEG was **not** flagged — ClamAV's EICAR test signature only matches at the start of a file, so this says nothing about real malware detection, which uses ClamAV's normal signatures.
- PostgreSQL refused `UPDATE` and `TRUNCATE` on `audit_logs` and `DELETE` on `approvals`.
- **Backup and restore drill:** `pg_dump` → restore into a new database → row counts identical for every table checked; the tamper-protection triggers came back with the restore. Uploaded files live in object storage and need their own backup (bucket versioning/replication).
- Pricing page served from the Docker web image shows the plans from the API.

## Added in this round

**Selling and getting paid** (`docs/BILLING.md`)
- Plans: 14-day free trial, then Starter ₹1,999, Growth ₹4,999 or Practice ₹11,999 a month (or $29/$69/$149). Enterprise is "contact us". **These prices are proposals for you to confirm.**
- Limits on documents per month, users and clients. Uploads, invitations and new clients stop when a trial ends, a plan ends, or a payment stays failed for 7 days. Existing documents can always be reviewed, approved and exported.
- Razorpay (UPI AutoPay, cards, e-mandate) and Stripe (international cards). Customers pay on the provider's page. Webhooks are signature-checked, idempotent, and cannot be replayed. A late event from an old subscription cannot cancel the current one.
- Subscription page with usage meters and cancellation. Trial and limit banners. Live pricing on the landing page.
- Super-admin can set a plan by hand for invoiced customers and pilots.
- The Platform admin page shows each organization's subscription, documents this month and **AI cost this month**.

**AI extraction for real-world layouts**
- With `ANTHROPIC_API_KEY` set:
  - Claude Haiku 5.5 reads each invoice first.
  - Claude Opus 5.5 retries only when required fields are missing or totals don't add up; the better result is kept.
  - Scanned pages are also sent as images.
- Guarantees:
  - Every value must still be found in the document.
  - Invoice, PO and tax-ID numbers must match exactly. Verification found and fixed a flaw here: one wrong digit used to pass as "verified".
  - A value read only from a page image is kept only if it nearly matches the OCR text. It is then marked unverified and low-confidence so a reviewer checks it.
- Estimated cost is recorded for every document.
- Each organization can turn AI extraction off in Settings.

**India and accounting software**
- GSTIN validation: format, state code and Luhn mod-36 check character. It accepts the published example GSTINs and catches every single-character typo. Invalid GSTINs raise a warning that explains the input-tax-credit consequence.
- Exports:
  - Tally XML purchase vouchers. These balance, and credit notes become debit notes.
  - QuickBooks Online bills CSV.
  - Xero bills CSV.
  - Audit log CSV.

**Security**
- ClamAV virus scanning on every upload. If the scanner is down, uploads are refused. Production refuses to start without it.
- Organizations can require two-factor login. Members without it see only a setup screen.
- Admins can reset a member's two-factor login. That signs the member out, emails them and is audit-logged. It is refused if the person also belongs to another organization.
- PostgreSQL triggers make `audit_logs` and `approvals` append-only.
- Optional Sentry-compatible error reporting, scrubbed of request bodies, cookies, auth headers and local variables.
- Email alerts to operators when processing fails unexpectedly.

**Product polish**
- Onboarding checklist.
- Removed the "Planned" placeholder pages (Workflows, AI assistant).
- Integrations page now lists the working file exports.
- Terms and Privacy updated for subscriptions, sub-processors and India's DPDP Act. They are still drafts with marked gaps.

## Not verified / known limitations

- **No real payment has been made.** Provider calls were tested with mocked responses and signed test payloads, not live Razorpay/Stripe test accounts.
- **AI extraction has not been run against the live API** (no key here). Its accuracy, cost and speed on real invoices are unknown. The cost figures in `docs/BILLING.md` are estimates from published per-token prices.
- **Extraction accuracy on real invoices is unknown.** Every evaluation so far used synthetic invoices from three templates.
- Tally, QuickBooks and Xero files follow the vendors' published import formats but have **not been imported into the real products**.
- GST: CGST/SGST/IGST are not yet separate fields, there is no inter- vs intra-state check, and GSTINs are not looked up on the GST portal.
- FinFlow does not yet issue GST tax invoices for its own subscription charges.
- Not deployed: no HTTPS, scheduled backups or uptime monitoring exist yet. Tenant isolation is enforced in application code; Postgres row-level security is not used.
- Legal pages are drafts. "Priority support" and a "data processing agreement" (Enterprise) are promises you need to be able to keep.

## Before you charge customers

1. Choose hosting, deploy with HTTPS, schedule off-host database and bucket backups.
2. Make one full test-mode purchase, renewal, failed payment and cancellation with Razorpay (and Stripe if you sell abroad).
3. Get an Anthropic API key. Run 50–100 consented real invoices from 2–3 pilot firms, and measure accuracy and cost per document before you fix prices.
4. Import a FinFlow Tally export into a copy of a pilot's company file.
5. Have a lawyer finish the Terms, Privacy notice and a data processing agreement. Set refund and support terms. Arrange GST invoicing for your own sales.
6. Get an external penetration test before onboarding firms at scale.
