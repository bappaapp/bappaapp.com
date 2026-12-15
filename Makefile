.PHONY: help db-up db-down api test test-backend test-dart analyze smoke admin mobile mobile-web

help:
	@echo "db-up        start Postgres (localhost:5434)"
	@echo "db-down      stop Postgres"
	@echo "api          run the Go API on :8080 (dev mode, +919800000000 is admin)"
	@echo "test         all unit and widget tests"
	@echo "analyze      go vet + dart/flutter analyze"
	@echo "smoke        end-to-end checks against the running API"
	@echo "admin        run the admin panel in Chrome"
	@echo "mobile       run the mobile app on a connected device or emulator"
	@echo "mobile-web   run the mobile app in Chrome (API_BASE_URL=... to point elsewhere)"

db-up:
	docker compose up -d --wait

db-down:
	docker compose down

api:
	cd backend && BOOTSTRAP_ADMIN_PHONE=+919800000000 go run ./cmd/api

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
	cd apps/admin && flutter run -d chrome

mobile:
	cd apps/mobile && flutter run

API_BASE_URL ?= http://localhost:8080

# Fixed port, so the browser keeps the app's saved language and login between runs.
mobile-web:
	cd apps/mobile && flutter run -d chrome --web-port 5300 --dart-define=API_BASE_URL=$(API_BASE_URL)
