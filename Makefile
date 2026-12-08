# Convenience targets (POSIX shells). On Windows use the commands in README.md directly.
PY ?= backend/.venv/bin/python

.PHONY: setup migrate seed api web worker test eval compose-up

setup:
	python -m venv backend/.venv && $(PY) -m pip install -r backend/requirements.lock
	cd frontend && npm ci

migrate:
	cd backend && ../$(PY) -m alembic upgrade head

seed:
	$(PY) scripts/seed_database.py

api:
	$(PY) -m uvicorn app.main:app --app-dir backend --reload --port 8000

web:
	cd frontend && npm run dev

worker:
	cd backend && ../$(PY) -m celery -A app.workers.celery_app worker --loglevel=info

test:
	bash scripts/run_tests.sh

eval:
	$(PY) scripts/generate_invoices.py --out datasets/synthetic/test --count 80 --seed 2026 --scan-rate 0.35
	$(PY) scripts/evaluate_extraction.py --data datasets/synthetic/test --report datasets/evaluation/report.json

compose-up:
	docker compose up --build
