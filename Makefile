.PHONY: help db-up db-down api test test-backend test-dart analyze smoke admin mobile mobile-web data-pull data-check data-push prod-token art

help:
	@echo "db-up        start Postgres (localhost:5434)"
	@echo "db-down      stop Postgres"
	@echo "api          run the Go API on :8080 (dev mode, admin@bappaapp.local is admin)"
	@echo "test         all unit and widget tests"
	@echo "analyze      go vet + dart/flutter analyze"
	@echo "smoke        end-to-end checks against the running API"
	@echo "admin        run the admin panel in Chrome"
	@echo "mobile       run the mobile app on a connected device or emulator"
	@echo "mobile-web   run the mobile app in Chrome (API_BASE_URL=... to point elsewhere)"
	@echo "data-pull      write content, config and strings from the API into data/"
	@echo "data-check     list data/ files that differ from the API"
	@echo "data-push      upload changed data/ files (API=https://bappaapp.com BAPPA_TOKEN=...)"
	@echo "prod-token     print a production admin token (SSH=user@server EMAIL=you@gmail.com)"
	@echo "art            rebuild the served pictures in apps/mobile/web/art from data/art (needs Pillow)"

# Google Sign-In clients (public IDs), as in k8s/backend.yaml.
GOOGLE_CLIENT_IDS ?= 119437797362-j3morgchncnm1pgpv2dfi1mgsiidgpmi.apps.googleusercontent.com,119437797362-ap9npoc2qs34529veku2r12hjggtiinb.apps.googleusercontent.com

db-up:
	docker compose up -d --wait

db-down:
	docker compose down

api:
	cd backend && BOOTSTRAP_ADMIN_EMAIL=admin@bappaapp.local GOOGLE_CLIENT_IDS=$(GOOGLE_CLIENT_IDS) go run ./cmd/api

test: test-backend test-dart

test-backend:
	cd backend && go test ./...

test-dart:
	cd packages/bappa_core && dart test
	cd apps/mobile && flutter test
	cd apps/admin && flutter test

analyze:
	cd backend && go vet ./...
	cd packages/bappa_core && dart analyze
	cd apps/mobile && flutter analyze
	cd apps/admin && flutter analyze

smoke:
	backend/scripts/smoke.sh
	cd packages/bappa_core && BAPPA_API=http://localhost:8080 dart test test/integration_test.dart

admin:
	cd apps/admin && flutter run -d chrome --web-port 5301

mobile:
	cd apps/mobile && flutter run

API_BASE_URL ?= http://localhost:8080

# Fixed port, so the browser keeps the app's saved language and login between runs.
mobile-web:
	cd apps/mobile && flutter run -d chrome --web-port 5300 --dart-define=API_BASE_URL=$(API_BASE_URL)

# Data files (data/: content, config, strings; see data/README.md). Against the local
# API a token for the dev admin is made on the fly; elsewhere set
# BAPPA_TOKEN (see prod-token).
API ?= http://localhost:8080
CONTENTSYNC = cd backend && BAPPA_TOKEN=$${BAPPA_TOKEN:-$$(go run ./cmd/api admin-token admin@bappaapp.local 1)} go run ./cmd/contentsync -api $(API)

data-pull:
	$(CONTENTSYNC) pull

data-check:
	$(CONTENTSYNC) -dry-run push

data-push:
	$(CONTENTSYNC) push

prod-token:
	@test -n "$(SSH)" -a -n "$(EMAIL)" || (echo "usage: make prod-token SSH=user@server EMAIL=you@gmail.com" >&2 && exit 1)
	@ssh $(SSH) 'sudo KUBECONFIG=/etc/kubernetes/admin.conf kubectl exec -n bappaapp deploy/backend -- /app/api admin-token $(EMAIL)'

art:
	python3 scripts/build_art.py
