# BappaApp

A daily bhakti companion for India: aartis, Panchang, naam jap and devotional document makers. Every screen, string, form and feature flag comes from backend config, so languages and festival campaigns go live without an app release.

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
make admin          # admin panel in Chrome; log in as admin@bappaapp.local
make mobile         # app on an emulator or device
make mobile-web     # the same app in Chrome, on http://localhost:5300
```

Login is with Google only. The backend checks the Google ID token against `GOOGLE_CLIENT_IDS` (see `backend/.env.example`). In dev (`APP_ENV=dev`) both apps also offer an email login that needs no Google setup. The email in `BOOTSTRAP_ADMIN_EMAIL` gets the admin role at startup.

Apps read the API address from `--dart-define=API_BASE_URL=...`. Without it, the mobile app uses `http://10.0.2.2:8080` on the Android emulator and `http://localhost:8080` elsewhere. A physical phone needs your machine's LAN address. `make mobile-web API_BASE_URL=https://...` points the web app elsewhere.

On the web the app keeps to phone width on wide screens, and biodata sharing downloads the PNG or PDF when the browser has no share sheet.

## Checks

```sh
make test       # Go unit tests, Dart and widget tests
make analyze    # go vet, dart/flutter analyze
make smoke      # with the API running: 55 end-to-end checks + live client tests
```

## How config drives the app

1. On launch the app downloads `GET /v1/i18n/{lang}` (merged with its fallback chain, cached with ETag) and `GET /v1/bootstrap?lang=&region=&app_version=`.
2. Bootstrap returns the home screen as a list of sections (`banner`, `aarti_of_day`, `jap_card`, ...), evaluated feature flags and master data. The app draws known section types and skips unknown ones.
3. Admins change these in **Config**: each save is a new draft version, **Publish** makes it live, and publishing an older version rolls back. A variant's scope (`langs`, `regions`, `min_app_version`, `starts_at`/`ends_at`, `priority`) decides who gets it, which is how a Ganeshotsav home screen runs only for Maharashtra during the festival.
4. Strings are edited side by side in **Strings**. A missing translation falls back (mr → hi → en).

## Biodata maker

- **Config**: `master.biodata` lists field sets (General, Marathi), designs (layout `classic`/`modern`/`minimal` + colours, some `premium`) and top lines (Ganesh, kuldevta, Shri, none). Each field set points at a form (`form.biodata`, `form.biodata_marathi`) whose fields, sections, options and limits the app draws and both sides validate. Adding a field or design is a config publish, not a release.
- **Three steps**: (1) **Details**, the profile itself, saved as a draft whenever the user likes, even half filled, and reopened to carry on; (2) **Design**, where the user's own biodata is shown in each design and they pick one, the top line and the languages; (3) **Share**. A biodata has a `status`: `draft` (values must be well formed, required fields may be empty) or `ready` (everything required is filled in). Older apps send no status, which counts as `ready`. Drafts reopen on Details, finished ones on Share, and leaving with unsaved changes offers to save a draft.
- **Storage**: biodatas are private to their owner (`/v1/biodatas`, login required, 20 per user); the photo is stored separately (JPEG/PNG, 2 MiB max).
- **Rendering** happens on the phone ([apps/mobile/lib/src/biodata](apps/mobile/lib/src/biodata)): the A4 sheet is a Flutter widget, so Devanagari and other Indic scripts shape correctly; it is captured as PNG and wrapped in a PDF for sharing. Labels can be in two languages side by side.
- Premium designs are refused (`403 premium_required`) until payments exist; the watermark is always on.

Everything an admin changes is written to `audit_log` (`GET /admin/v1/audit`).

## Greeting and invitation makers

- **Config**: `master.cards` lists occasions (Diwali, Ganesh Chaturthi, griha pravesh, Satyanarayan puja, ...) with their kind (`greeting` or `invite`), motif (`diya`, `kalash`, `toran`, `mandala`), suggested messages and allowed designs; designs are a layout plus colours. Modern layouts come first: `aurora` (soft colour glows behind a frosted panel), `poster` (big left-aligned type) and `photo` (the user's own photo under a dark fade); the traditional `festive`, `night` and `rangoli` follow. Fields come from `form.card_greeting` and `form.card_invite`. A new festival is a config publish.
- **Made for posting**: each card comes in two sizes, **Post** (4:5, 1080 × 1350, for the Instagram feed and WhatsApp chats) and **Status** (9:16, 1080 × 1920, for WhatsApp status and Instagram stories). Status cards keep text out of the top and bottom bands that those apps cover. Dates are written out (रविवार, 24 जानेवारी 2027) from the `month.*` and `weekday.*` strings.
- **No login, no upload**: cards are drawn on the phone ([apps/mobile/lib/src/cards](apps/mobile/lib/src/cards)) and shared as PNG, or PDF for invitations. A photo for the `photo` layout stays in memory and leaves the phone only inside the shared card. Names and venue are remembered on the device for the next card.
- Motifs are painted in code, so there are no image assets to license.

## Library (the middle tab)

- **Shelves from config**: `master.library` lists the shelves: aartis, stotras, mantras and home remedies today. Each has a name, a description, an icon or glyph, a gradient, a layout (`verse`, centred like an aarti book, or `prose`), an optional note shown above every item (remedies carry a "see a doctor" note), and its categories (deities for aartis, stotras and mantras; cold and cough, digestion, skin and hair, sleep for remedies). A new shelf, such as vrat kathas, is a config publish plus content, with no app release.
- **Content**: an item's `type` puts it on a shelf and its `category` in a category. `GET /v1/library` returns the shelves with how many published items each shelf and category holds; `GET /v1/content?type=&category=` lists them.
- **App**: shelves, then categories ("All" first; empty ones hidden), then the list, then the reading page. A shelf with a single category opens straight on its list, and an empty shelf shows "coming soon".
- **Data lives in [data/](data)** as JSON files: library items in `content/<shelf>/<category>/<slug>.json`, the shelves and categories in `config/master.library.json`, and their names in `strings/library.json`. To change any of it, edit a file and run `make data-push`. For production, add `API=https://bappaapp.com` and a token. See [data/README.md](data/README.md). Migrations seed only the first set of items.

## Daily darshan

- **Config**: `master.darshan` lists the deities. Each one has a name string, a mantra, a meaning string, a symbol (श्री, ॐ, हरि, राम), its own colours and optionally an aarti slug and an `image_url`. The same config maps each weekday to a deity (Mon Shiv, Tue Ganesh, Wed Vitthal, Thu Datta, Fri Devi, Sat Hanuman, Sun Surya) and maps festival keys to deities.
- **Rule**: `GET /v1/darshan?date=&region=&lang=` returns the deity for the date (default: today in IST). If a mapped festival falls on that date in `festival_dates`, for the region or `ALL`, it wins over the weekday. Festival dates are entered by admins, so overrides only work once those dates are added.
- **App**: the home card shows the deity, the mantra and any festival. It opens a page with the mantra, its meaning and a link to the aarti, and a **Share on status** button draws a 9:16 card on the phone. The day's darshan is cached on the device, so it still shows offline.
- **Art**: deities are drawn in code (a halo, a mandala and the symbol) until licensed photos exist. Setting a deity's `image_url` (https) shows the photo instead, with no app release.

## App design

The look is built on the logo ([logo.png](logo.png)) and its orange, `#FF5722`. It lives in [apps/mobile/lib/src/ui](apps/mobile/lib/src/ui):
- `theme.dart` holds the palette: the logo orange with gold as its one accent, on warm sand backgrounds (one theme, no dark mode). It also holds the gradients and component styles.
- `widgets.dart` holds the shared pieces: `BrandMark` (the logo on a white tile), the mandala motif, gradient panels and headers, the entrance animation and the 108-bead mala ring.

Screens use these rather than their own colours.

**Icons**: the Android launcher icon (adaptive and legacy), the splash logo, the web icons and the favicon are all made from `logo.png`. If the logo changes, regenerate them all.

Fonts are bundled so Indic text looks the same everywhere and offline: Mukta for the interface (Latin + Devanagari) and Tiro Devanagari Marathi for headings and lyrics. Both are under the SIL Open Font License (`apps/mobile/assets/fonts/OFL-*.txt`). Other scripts (Tamil, Telugu, ...) fall back to the system font until their Noto fonts are added.

## Deploy (bappaapp.com)

Same setup as the zshala services, on the same Kubernetes node:
- Every push to `main` runs the tests, builds two images (`ghcr.io/bappaapp/bappaapp-backend` and `bappaapp-web`, the Flutter web app behind nginx), bumps their tags in [k8s/](k8s) and commits. See [.github/workflows/deploy.yml](.github/workflows/deploy.yml).
- ArgoCD syncs [k8s/](k8s) into the `bappaapp` namespace: Postgres (its own volume), the API and the web app. The ingress serves the app at `bappaapp.com`, the API at `bappaapp.com/v1`, and redirects `www` to the bare domain. `admin.` and `api.bappaapp.com` belong to zshala and are left alone.
- Secrets come from configs-prod (`bappaapp/prod.env`). The one-time setup is infra's `make deploy-bappaapp`, run from the home network or VPN.
- Migrations run when the API starts, so a new release brings its data with it.
- Google login works in production once `GOOGLE_CLIENT_IDS` is set in the backend's config secret. Until then, saving a biodata and the admin app don't work there; everything else does.

## API overview

| Area | Public | Logged in / admin |
| --- | --- | --- |
| Auth | `GET /v1/auth/providers`, `POST /v1/auth/google` (`/v1/auth/dev` in dev) | `GET /v1/me` |
| i18n | `GET /v1/languages`, `GET /v1/i18n/{lang}` | `GET/PUT /admin/v1/languages`, `GET /admin/v1/i18n`, `PUT /admin/v1/i18n/{lang}/{key}` |
| Config | `GET /v1/bootstrap`, `GET /v1/forms/{key}` | `/admin/v1/config/...` drafts, publish, unpublish, preview |
| Content | `GET /v1/content`, `GET /v1/content/{slug}` | `GET/PUT /admin/v1/content/{slug}` |
| Festivals | `GET /v1/festivals` | `PUT/DELETE /admin/v1/festivals/{key}/{date}` |
| Biodata | | `GET/POST /v1/biodatas`, `GET/PUT/DELETE /v1/biodatas/{id}`, `GET/PUT/DELETE /v1/biodatas/{id}/photo` |
| Mandals (API only, not in the apps) | `GET /v1/mandals`, `GET /v1/mandals/{id}`, ledger if public | create, follow, members, receipts, expenses |

Roles: `admin` (everything), `editor` (config, content, strings), `translator` (strings, draft content). Mandal roles (`admin`, `treasurer`, ...) are separate and per mandal.

## Not built yet

Daily Panchang calculation (M2), saved and editable invitations, biodata payments, kundali chart and photo cropping, audio playback, Redis cache. See the module list in the requirements.
