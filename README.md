# BappaApp

A daily bhakti companion for India: aartis, Panchang, naam jap, mandal tools and devotional document makers. Every screen, string, form and feature flag comes from backend config, so languages and festival campaigns go live without an app release.

Requirements: [docs/requirements.md](docs/requirements.md).

## Layout

| Path | What | Stack |
| --- | --- | --- |
| `backend/` | HTTP API, migrations, seed data | Go, Postgres (pgx) |
| `packages/bappa_core/` | API client, models, `Strings` (i18n) shared by both apps | Dart |
| `apps/mobile/` | Devotee app (Android, iOS) | Flutter |
| `apps/admin/` | Admin panel for strings, config and content | Flutter web |

The Dart projects are one [pub workspace](https://dart.dev/tools/pub/workspaces): run `flutter pub get` once at the repo root.

## Run it locally

Needs Go 1.27+, Flutter 3.50+, Docker.

```sh
make db-up          # Postgres on localhost:5434
make api            # API on :8080; migrations and seed data apply on start
make admin          # admin panel in Chrome; log in with +919800000000
make mobile         # app on an emulator or device
```

In dev (`APP_ENV=dev`) the OTP is logged and returned in the API response, so no SMS is needed. The admin panel fills it in for you. The phone in `BOOTSTRAP_ADMIN_PHONE` gets the admin role at startup.

Apps read the API address from `--dart-define=API_BASE_URL=...`. Without it, the mobile app uses `http://10.0.2.2:8080` on the Android emulator and `http://localhost:8080` elsewhere. A physical phone needs your machine's LAN address.

## Checks

```sh
make test       # Go unit tests, Dart and widget tests
make analyze    # go vet, dart/flutter analyze
make smoke      # with the API running: 28 end-to-end checks + live client tests
```

## How config drives the app

1. On launch the app downloads `GET /v1/i18n/{lang}` (merged with its fallback chain, cached with ETag) and `GET /v1/bootstrap?lang=&region=&app_version=`.
2. Bootstrap returns the home screen as a list of sections (`banner`, `aarti_of_day`, `jap_card`, ...), evaluated feature flags and master data. The app draws known section types and skips unknown ones.
3. Admins change these in **Config**: each save is a new draft version, **Publish** makes it live, and publishing an older version rolls back. A variant's scope (`langs`, `regions`, `min_app_version`, `starts_at`/`ends_at`, `priority`) decides who gets it, which is how a Ganeshotsav home screen runs only for Maharashtra during the festival.
4. Strings are edited side by side in **Strings**. A missing translation falls back (mr → hi → en).

Everything an admin changes is written to `audit_log` (`GET /admin/v1/audit`).

## API overview

| Area | Public | Logged in / admin |
| --- | --- | --- |
| Auth | `POST /v1/auth/otp/request`, `/verify` | `GET /v1/me` |
| i18n | `GET /v1/languages`, `GET /v1/i18n/{lang}` | `GET/PUT /admin/v1/languages`, `GET /admin/v1/i18n`, `PUT /admin/v1/i18n/{lang}/{key}` |
| Config | `GET /v1/bootstrap`, `GET /v1/forms/{key}` | `/admin/v1/config/...` drafts, publish, unpublish, preview |
| Content | `GET /v1/content`, `GET /v1/content/{slug}` | `GET/PUT /admin/v1/content/{slug}` |
| Festivals | `GET /v1/festivals` | `PUT/DELETE /admin/v1/festivals/{key}/{date}` |
| Mandals | `GET /v1/mandals`, `GET /v1/mandals/{id}`, ledger if public | create, follow, members, receipts, expenses |

Roles: `admin` (everything), `editor` (config, content, strings), `translator` (strings, draft content). Mandal roles (`admin`, `treasurer`, ...) are separate and per mandal.

## Not built yet

Daily Panchang calculation (M2), biodata, invitation and greeting makers (M4, M5), mandal screens in the app beyond the list, audio playback, SMS/WhatsApp OTP sender for production, Redis cache, bundled Indic fonts. See the module list in the requirements.
