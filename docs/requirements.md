# BappaApp: devotional super-app for India, research and requirements

Last updated: 2026-12-16 · Source doc: [Claude Docs](https://claude.ai/artifact/8ESJNxSRb3ivi7SH4LB1Qn)

## Executive summary

BappaApp should launch as a free, ad-light **daily bhakti companion**: aarti and chalisa with synced lyrics, a Panchang and festival calendar, a naam-jap counter and personal puja reminders. Every screen and every piece of content comes from backend configuration in the user's own language. Two features set it apart from Sri Mandir, VAMA and Utsav, which make their money from paid online pujas:

1. **Community and mandal tools.** Ganeshotsav and Navratri mandals, bhajan mandalis, dindi and pad-yatra groups get their own pages, events, member lists and transparent donation ledgers.
2. **Devotional document creation.** Users make marriage biodata, festival invitations, greeting cards and shraddha and puja sankalp sheets from templates, in any Indian script, and share them on WhatsApp.

Paid pujas, prasad delivery and astrology come later, once there is daily use to build on.

**Positioning:** *Your daily bhakti, in your language, with your community.*

**Launch focus:** Maharashtra, with Marathi, Hindi and English first, built around Ganeshotsav. The brand name *Bappa* already belongs to that culture. The config-driven design lets new languages, deities and regions go live without an app release.

## Market research

Indian faith-tech is growing and still young. The leader makes most of its money from paid pujas and offerings. Free daily use and community tools are not well served. India's top 10 religious apps grew monthly active users 60% and downloads 50% in H1 2025 ([TechCrunch](https://techcrunch.com/2025/06/30/sri-mandir-keeps-investors-hooked-as-digital-devotion-grows)). Religious-tech funding in India peaked at $50.5M in 2024 (same source). The wider religious and spiritual market was put at $58.56 Bn in 2023, growing about 10% a year ([Inc42](https://inc42.com/startups/9-spiritual-tech-startups-transforming-indias-faith-market)).

### Main players

| App | What it does | Scale reported | How it earns |
| --- | --- | --- | --- |
| [Sri Mandir](https://techcrunch.com/2025/06/30/sri-mandir-keeps-investors-hooked-as-digital-devotion-grows) (AppsForBharat) | Online puja and chadhava at 300+ temples, aarti, Panchang, prasad delivery | 40M+ downloads, about 3.5M MAU, about 55% six-month retention, $12M+ revenue run rate (early 2025) | 20 to 25% commission from temples, merchandise |
| [VAMA](https://inc42.com/startups/9-spiritual-tech-startups-transforming-indias-faith-market) | Online puja, temple offerings, astrology | 250+ partner temples, 300+ astrologers | Puja fees, consultations |
| [Utsav](https://inc42.com/startups/9-spiritual-tech-startups-transforming-indias-faith-market) | Online puja, prasad delivery, communities | 1 lakh+ active users, 10,000 religious communities | Puja fees, prasad |
| [Temple Connect](https://inc42.com/startups/9-spiritual-tech-startups-transforming-indias-faith-market) | Temple information, e-poojan, queue management | 7,000+ temples onboarded | Temple services |
| [Astrotalk](https://inc42.com/startups/9-spiritual-tech-startups-transforming-indias-faith-market) | Paid chat and call with astrologers | 15,000+ astrologers, FY24 profit INR 94 Cr | Per-minute consultations |
| Marriage biodata maker apps | Biodata templates and PDF export | Many small single-purpose apps | Paid templates, ads |

### What the numbers say

- **Spend is low at home and high abroad.** Sri Mandir users spend about ₹600 to 800 on average in India and about ₹7,000 abroad. About 20% of its revenue comes from the diaspora ([TechCrunch](https://techcrunch.com/2025/06/30/sri-mandir-keeps-investors-hooked-as-digital-devotion-grows)). A free, habit-forming core with later paid services matches this.
- **Users are not only big-city.** Sri Mandir's Indian users split evenly between tier-1 and tier-2 towns, and 30% are under 35 (same source). The app must work well on low-end Android and slow networks, in regional languages.
- **Only 20 to 25% of Indian users pay** for both prayers and offerings (same source). Most people come for daily, free devotion.

### Gaps BappaApp can fill

1. **Community.** No leading app gives a Ganeshotsav mandal, bhajan mandali or dindi group its own space, with members, events, collection receipts and accounts. Today this runs on WhatsApp groups and paper receipt books.
2. **Creation tools.** Biodata, invitations and greeting cards live in separate single-purpose apps, mostly in English or Hindi only.
3. **Regional depth.** The leaders are pan-India and Hindi-first. Marathi, Kannada, Telugu, Tamil and Gujarati users get thin, translated content, not their own sampradaya, saints and festivals.
4. **Tradition-specific content.** The Varkari path (abhang, haripath, Pandharpur wari), Ashtavinayak and Jyotirlinga circuits, and regional saints have little dedicated digital support.

## Target users and personas

The first users are families who already do daily puja at home. The people who grow the app are the mandal and family organisers who bring everyone else in.

| Persona | Who | Needs | Key features |
| --- | --- | --- | --- |
| Daily devotee | Women and men aged 40 to 65, tier-1 to tier-3 towns, regional language first, often a shared or low-end Android phone | Aarti lyrics in their script, tithi and vrat dates, reminders, audio that plays offline | Aarti and chalisa player, Panchang, vrat calendar, large text mode |
| Young bhakt | Aged 18 to 35, urban, bilingual, active on Instagram and WhatsApp | Short, shareable content, streaks, festival greetings, meaning of mantras | Daily darshan card, jap streaks, greeting card maker, explainers |
| Mandal organiser | Secretary or treasurer of a Ganeshotsav, Navratri or bhajan mandal | Member list, collection receipts, accounts, event schedule, volunteer duties, announcements | Mandal pages, digital receipts, donation ledger, event and duty planner |
| Family organiser | Parent or elder planning a wedding, griha pravesh, shraddha or naming ceremony | Biodata, invitations, muhurat, samagri list, pandit contact | Biodata maker, invitation maker, muhurat finder, puja checklists |
| NRI devotee | Indian diaspora in the US, UK, UAE, Canada, Australia | Festival dates in local time zone, connection to the home temple, guidance for rituals without a priest | Time-zone-aware Panchang, step-by-step puja guides, online seva (later) |
| Temple or pandit | Small temple trust, independent pandit or kirtankar | Visibility, bookings, live darshan, event notices | Temple page, pandit profile, live stream link, booking requests (later) |

Accessibility matters for the oldest and least literate users: large-text mode, audio-first navigation, and full use without typing.

## Feature modules and phasing

The MVP has seven modules that bring people back every day and make the app worth sharing. Payments-heavy and partner-heavy features come in later phases.

| Module | What it covers | Phase |
| --- | --- | --- |
| M1 Aarti, bhajan and stotra library | Lyrics in every script, transliteration, meaning, audio with synced lines, offline download | MVP |
| M2 Panchang and festival calendar | Daily tithi, nakshatra, yoga, karana, sunrise, Rahu kaal, vrat and festival list by region and location | MVP |
| M3 My puja (personal space) | Ishta devta, home altar screen, daily reminders, naam-jap counter with streaks | MVP |
| M4 Biodata maker | Marriage biodata from templates in any language, with photo and kundali details, PDF and image export | MVP |
| M5 Greeting and invitation maker | Festival greetings, Ganpati sthapana and visarjan invites, puja invites, WhatsApp share with app link | MVP |
| M6 Mandal and community | Mandal page, members, events, announcements, digital receipts, donation ledger | MVP |
| M7 Accounts, settings and language | Phone OTP login, language and region choice, notification settings | MVP |
| M8 Puja vidhi guides | Step-by-step guided pujas (Ganesh sthapana, Satyanarayan, Lakshmi puja) with samagri lists and audio | Phase 2 |
| M9 Temple directory and live darshan | Temple pages, timings, live stream links, Ashtavinayak and Jyotirlinga circuits | Phase 2 |
| M10 Muhurat finder | Muhurat for marriage, griha pravesh, vehicle purchase and naming, based on Panchang rules | Phase 2 |
| M11 Granth and katha reader | Gita, Dnyaneshwari, Ramayan, vrat kathas, chapter by chapter with audio | Phase 2 |
| M12 Event tickets and seva booking | Mandal events, bhandara and seva volunteer signup, payments through UPI | Phase 2 |
| M13 AI bhakti assistant | Answers on rituals, meanings and festival dates, grounded in the app's own content | Phase 2 |
| M14 Online puja and chadhava | Paid pujas at partner temples, video proof, prasad delivery | Phase 3 |
| M15 Pandit and kirtankar booking | Verified profiles, availability, booking and payment | Phase 3 |
| M16 Astrology and kundali matching | Kundali, guna milan linked to the biodata, paid consultations | Phase 3 |
| M17 Devotional store | Puja samagri, murtis, books, festival kits | Phase 3 |
| M18 Yatra planner | Pilgrimage itineraries, group yatra coordination, dindi tracking | Phase 3 |

## Functional requirements (MVP)

Each requirement has an ID so it can be traced to design, tickets and tests. Later-phase modules get detailed requirements before their phase starts.

### M1 Aarti, bhajan and stotra library

- **FR-1.1** Browse content by deity (Ganesh, Shiv, Vishnu, Krishna, Ram, Hanuman, Devi, Vitthal, Datta, Sai, Khandoba and others, all from config), by type (aarti, chalisa, stotra, abhang, bhajan, mantra) and by occasion.
- **FR-1.2** Show each item's lyrics in its original script. Optional transliteration into the user's script and an optional meaning in the user's language.
- **FR-1.3** Play audio with the current line highlighted. Support loop, repeat count, speed control and background play with lock-screen controls.
- **FR-1.4** Download audio and lyrics for offline use. Show storage used.
- **FR-1.5** Favourites, playlists (for example "Morning aarti"), recently played.
- **FR-1.6** Full-screen "aarti mode": large lyrics, optional diya and bell animation, screen stays on.
- **FR-1.7** Search across all scripts, including searching Devanagari content with Roman spelling ("sukhkarta" finds सुखकर्ता).
- **FR-1.8** Share a lyric card image or a deep link to WhatsApp.

### M2 Panchang and festival calendar

- **FR-2.1** Daily Panchang for the user's location: tithi, paksha, nakshatra, yoga, karana, sunrise, sunset, moonrise, Rahu kaal, Gulika, Yamaganda, Abhijit and Brahma muhurat.
- **FR-2.2** Support Amanta and Purnimanta month systems and regional calendars (Shaka, Vikram Samvat, Tamil, Malayalam, Bengali). The default comes from the user's region.
- **FR-2.3** Festival and vrat list by month: Ekadashi, Sankashti and Angarki Chaturthi, Pradosh, Purnima, Amavasya, regional festivals. Each item links to its katha, vidhi and aartis.
- **FR-2.4** The user picks which vrats and festivals to be reminded about. Reminders go out the evening before and at sunrise.
- **FR-2.5** Correct dates and times for NRI users in their own time zone.
- **FR-2.6** Monthly calendar view that can be shared as an image.

### M3 My puja

- **FR-3.1** At onboarding the user chooses an ishta devta, a region and a language. The home screen is personalised from these.
- **FR-3.2** Virtual altar: deity image, tap to offer flowers, light a diya, ring a bell, with sound.
- **FR-3.3** Naam-jap counter with mala of 108, target counts, haptic feedback, a lifetime total and daily streaks.
- **FR-3.4** Daily reminders at times the user sets (for example morning puja, evening aarti).
- **FR-3.5** Sankalp tracker: the user sets a goal (for example 21 days of Hanuman Chalisa) and tracks progress.

### M4 Biodata maker

- **FR-4.1** Guided form: personal details, education, occupation, family, gotra, kul devta, rashi, nakshatra, nadi, gan, height, complexion, contact, expectations. Every field is defined in backend config, with per-community field sets (for example Marathi, Gujarati, Tamil Brahmin, Jain).
- **FR-4.2** At least 20 templates at launch, each with a choice of deity header (Ganesh, Kul devta) and an opening shloka.
- **FR-4.3** Field labels and content in any supported language. One biodata can be shown in two languages side by side.
- **FR-4.4** Photo upload with crop. Optional kundali chart entered by hand or generated from birth details.
- **FR-4.5** Export as PDF and image. Share to WhatsApp. The free tier carries a small app watermark; premium templates and removing the watermark are paid.
- **FR-4.6** Saved biodatas can be edited later. Data stays private to the user unless they share it.

### M5 Greeting and invitation maker

- **FR-5.1** Templates per festival and occasion, published from the admin panel ahead of each festival.
- **FR-5.2** The user edits names, dates, venue and message, in any script, and adds a photo.
- **FR-5.3** Invitation types: Ganpati sthapana, Satyanarayan puja, griha pravesh, naming ceremony, mandal events.
- **FR-5.4** Export as an image, a short video and a web link with an RSVP option.

### M6 Mandal and community

- **FR-6.1** Anyone can create a mandal or group page (Ganeshotsav, Navratri, bhajan mandal, dindi, satsang). Verification adds a badge after document checks.
- **FR-6.2** Roles: admin, treasurer, volunteer, member, follower.
- **FR-6.3** Event schedule (sthapana, daily aarti times, cultural programmes, visarjan route and time), with reminders to followers.
- **FR-6.4** Announcements and photo and video posts to followers. Comments can be switched off.
- **FR-6.5** Collection receipts: the treasurer records a cash or UPI donation and the donor gets a digital receipt by SMS or WhatsApp. This replaces the paper receipt book.
- **FR-6.6** Ledger of income and expenses with a public summary the mandal can choose to show, and a CSV and PDF export.
- **FR-6.7** Volunteer duty roster for aarti, security, prasad and visarjan.
- **FR-6.8** Discover mandals nearby on a map, and follow them.

### M7 Accounts, settings and language

- **FR-7.1** Login by phone OTP. Browsing works without login; saving, creating and community features need it.
- **FR-7.2** Language can be changed at any time without restarting the app.
- **FR-7.3** Family profiles: one account can save biodatas and reminders for family members.
- **FR-7.4** The user can export and delete all their data.

## Multilingual and backend-driven configuration

The app holds no hard-coded text, menus, deities, festivals or form fields. The backend sends all of them, so the team can add a language, a region or a festival campaign from the admin panel the same day, without an app store release.

### Languages

- **CFG-1** Launch with Marathi, Hindi and English. Add Gujarati, Kannada, Telugu, Tamil, Bengali, Malayalam, Odia and Punjabi in Phase 2, and the rest of the 22 scheduled languages as content allows.
- **CFG-2** UI strings live in a backend translation table keyed by string ID and language. The app downloads the bundle for the chosen language, caches it, and falls back to Hindi, then English, for any missing key.
- **CFG-3** Strings support plurals and variables (for example "{count} jap completed today").
- **CFG-4** Content has its own translations, separate from UI strings. One aarti has one original-script text plus transliterations and meanings per language, each with a review status.
- **CFG-5** Correct rendering of every Indic script with bundled fonts (Noto family) so text never shows as boxes on older phones. Numbers can show in local digits (१२३) or Western digits by user choice.
- **CFG-6** Admin can mark a language as draft, beta or live. Only live languages show in the picker.

### Server-driven UI

- **CFG-7** The home screen is a list of sections (banner, today's Panchang, festival countdown, aarti of the day, mandal feed, create shortcuts) sent by the server. Order, visibility and content can differ by language, region, deity, app version and date.
- **CFG-8** Festival campaigns: admin schedules a theme (colours, banner, featured content, notification copy) with start and end dates, for example Ganeshotsav from Bhadrapada Shukla Chaturthi to Anant Chaturdashi.
- **CFG-9** Feature flags turn any module on or off per region, language, app version or user cohort, with percentage rollout.
- **CFG-10** Master data in config: deities (names in every language, images, associated days), content categories, festivals and their Panchang rules, regions and their calendar systems, biodata field sets, template catalogues.
- **CFG-11** Form definitions (biodata, mandal registration, receipts) are JSON schemas from the server: field type, label key, validation, options, required or optional, order.
- **CFG-12** Every config change is versioned, has an audit log of who changed what, can be previewed on a test device, and can be rolled back.

### Admin panel

- **CFG-13** Web admin with roles: super admin, content editor per language, translator, reviewer, community moderator, finance.
- **CFG-14** Translation workflow: machine draft (for example with an LLM or IndicTrans), human edit, devotional reviewer sign-off, publish.
- **CFG-15** Content upload in bulk (CSV or JSON plus audio files) with checks for missing scripts, broken audio and duplicate entries.

## Non-functional requirements

The app must run well on a ₹8,000 Android phone on a 3G connection, and must handle a tenfold traffic spike on festival mornings.

| ID | Area | Requirement |
| --- | --- | --- |
| NFR-1 | Devices | Android 8 and later with 2 GB RAM; iOS 15 and later. Android first, since most target users are on Android. |
| NFR-2 | App size | Install size under 30 MB. Audio, fonts for other scripts and templates download on demand. |
| NFR-3 | Speed | Cold start under 3 seconds on a low-end phone. Home screen shows from cache first, then refreshes. |
| NFR-4 | Offline | Downloaded aartis, the cached Panchang for the next 30 days, the jap counter and saved biodatas all work offline. |
| NFR-5 | Scale | Plan for 10x normal load on Ganesh Chaturthi, Diwali, Navratri and Mahashivratri mornings. Static content and audio served from a CDN. |
| NFR-6 | Availability | 99.9% uptime for APIs; the app must stay usable from cache if the backend is down. |
| NFR-7 | Accuracy | Panchang and festival dates checked against at least two published regional panchangs before each year starts. |
| NFR-8 | Accessibility | Large-text mode, screen reader labels, high-contrast theme, audio prompts for low-literacy users. |
| NFR-9 | Security | OTP rate limiting, encrypted storage of personal data, role-based access in the admin panel, audit logs for money records. |
| NFR-10 | Privacy | Biodata and family data private by default. Compliance with India's Digital Personal Data Protection Act, 2023: consent, purpose limits, data deletion on request. |
| NFR-11 | Observability | Crash reporting, performance monitoring and product analytics with events defined per module. |
| NFR-12 | Data use | Data saver mode: no autoplay video, low-bitrate audio, images compressed for slow networks. |

## Suggested technical architecture

A single cross-platform mobile app renders screens from server config; a modular backend serves config, content and community data, with heavy caching for festival-day spikes.

```mermaid
flowchart TB
    subgraph Clients
        MA["Mobile app<br/>Android, iOS, server-driven UI"]
        AP["Admin panel (web)<br/>Content, config, translations"]
        SP["Share pages (web)<br/>Invites, biodata links, RSVP"]
    end
    GW["API gateway<br/>OTP auth, rate limits, response cache"]
    subgraph Services["Backend services"]
        CFG["Config and i18n<br/>Strings, flags, home layout<br/>Forms, campaigns, versions"]
        CON["Content<br/>Aartis, audio, granths<br/>Transliteration, search"]
        PAN["Panchang engine<br/>Tithi, muhurat, festivals<br/>Per location and time zone"]
        COM["Community and ledger<br/>Mandals, events, members<br/>Receipts, ledger, duties"]
        CRE["Creator<br/>Biodata, invites, greetings<br/>Renders PDF, image, video"]
        USR["Users and notifications<br/>Profiles, family, reminders<br/>Push, SMS, WhatsApp"]
    end
    PG[("PostgreSQL<br/>Users, mandals, money")]
    RD[("Redis<br/>Hot config cache")]
    CDN[("Storage and CDN<br/>Audio, images, PDFs")]
    EXT["External services<br/>SMS, push, UPI, LLM"]

    MA --> GW
    AP --> GW
    SP --> GW
    GW --> Services
    Services --> PG
    Services --> RD
    Services --> CDN
    Services -.-> EXT

    style CFG stroke-width:3px
```

The **Config and i18n** service is the heart of the design: the app asks it for the string bundle, home layout, feature flags and form schemas for the user's language and region, and caches the answer on the phone.

| Layer | Suggested choice | Why |
| --- | --- | --- |
| Mobile | Flutter (or React Native) | One codebase for Android and iOS, good Indic text rendering, server-driven UI patterns available |
| Admin panel | React or Next.js web app | Fast to build forms, tables and preview screens |
| Backend | Node.js (NestJS) or Go, as modular services behind one gateway | Start as a modular monolith; split services only when load needs it |
| Database | PostgreSQL with JSONB for config and form schemas | Relational data for money and members, flexible JSON for config |
| Cache | Redis, plus on-device cache | Config and Panchang are read far more than written |
| Files | Object storage (S3 or GCS) behind a CDN | Audio and images must load fast across India |
| Search | Typesense or OpenSearch with Indic transliteration | Find सुखकर्ता by typing "sukhkarta" |
| Panchang | Swiss Ephemeris-based calculation, verified against regional panchangs | Accurate to the user's location and time zone |
| Rendering | Server-side rendering of templates to PDF and image, with Indic fonts | Same output on every phone |
| Messaging | FCM and APNs push, SMS OTP, WhatsApp Business API | WhatsApp is where users share and receive |
| Hosting | Cloud region in India (Mumbai) | Low latency and data residency |

## Monetization model

Devotion stays free; users pay for creation tools, organiser tools and services. No ads interrupt an aarti, jap or puja screen.

| Stream | Phase | Who pays | Model |
| --- | --- | --- | --- |
| Premium templates (biodata, invites, greetings) | MVP | Families | Pay per template or a yearly pass; watermark removal |
| BappaApp Plus subscription | MVP | Daily devotees | Ad-free, all audio offline, premium themes, family profiles |
| Mandal Pro | Phase 2 | Mandals | Yearly fee for receipts beyond a free limit, ledger exports, sponsor pages, custom invite templates |
| Sponsored content | Phase 2 | Brands (puja samagri, sweets, jewellery) | Festival banners and sponsored greeting templates, clearly labelled |
| Event tickets and seva | Phase 2 | Mandals and their visitors | Small fee per paid ticket or booking |
| Online puja and chadhava | Phase 3 | Devotees, especially NRIs | Commission from temples, as Sri Mandir does |
| Pandit and astrology bookings | Phase 3 | Families | Commission per booking |
| Devotional store | Phase 3 | Devotees | Margin on samagri, murtis and festival kits |

The NRI user is the most valuable: Sri Mandir reports average spend about ten times higher abroad than in India ([TechCrunch](https://techcrunch.com/2025/06/30/sri-mandir-keeps-investors-hooked-as-digital-devotion-grows)). Pricing should be regional, with an international tier.

## Compliance, content rights and cultural sensitivity

The biggest risks are audio rights, money handled for mandals, and content that offends a tradition.

### Content rights

- Traditional lyrics are mostly public domain, but **recordings are not**. Popular aarti recordings belong to music labels. Either license them, commission original recordings from local singers and bhajan mandals, or accept user recordings with a rights declaration.
- Deity images and temple photos need a license or permission from the temple trust. Commission an original illustrated deity set for the app.
- Translations and meanings written for the app are owned by BappaApp; keep contributor agreements.

### Money and legal

- Mandal collections: BappaApp records receipts and does not hold the money in the MVP. Donations go directly to the mandal's UPI ID. This avoids acting as a payment aggregator.
- Later, when the app collects money (tickets, online puja), use a licensed payment gateway, issue GST invoices, and check whether 80G receipts apply for registered trusts.
- Public charitable trusts in Maharashtra are registered with the Charity Commissioner. The app can show the registration number on verified mandal pages.
- Privacy under the Digital Personal Data Protection Act, 2023 (see NFR-10). Biodata holds sensitive personal and family details.

### Cultural sensitivity

- Every devotional text is reviewed by a person who knows that tradition before publishing. Machine translation is never published unreviewed.
- Show traditions as they are; do not rank deities, sects or sampradayas.
- Biodata templates must not include fields or filters that promote caste discrimination beyond what the user chooses to fill in. Caste, sub-caste and gotra are optional fields.
- No ads on puja, aarti or jap screens. No ads for alcohol, meat or gambling anywhere.
- Community moderation: report button, keyword filters in every language, moderators who speak each launch language.
- Never make claims that a puja or product guarantees outcomes (health, wealth, marriage).

## Roadmap and success metrics

The MVP should be live before Ganeshotsav 2027, the festival with the highest intent for a Bappa-branded app. Each phase starts only when the gate before it is passed.

```mermaid
flowchart LR
    P1["Build MVP<br/>Jan to Jun 2027<br/>Modules M1 to M7<br/>Admin panel, config<br/>Mr, Hi, En content"]
    G1{{"Gate 1<br/>MVP feature complete<br/>Panchang verified"}}
    P2["Beta and launch<br/>Jul to Sep 2027<br/>Closed mandal beta<br/>Public launch before<br/>Ganesh Chaturthi"]
    G2{{"Gate 2<br/>Retention target met<br/>Mandals want to renew"}}
    P3["Phase 2: grow<br/>Oct 2027 to Mar 2028<br/>Modules M8 to M13<br/>8 more languages<br/>Mandal Pro, tickets"]
    G3{{"Gate 3<br/>Paid users growing<br/>Payments licensed"}}
    P4["Phase 3: services<br/>From Apr 2028<br/>Modules M14 to M18<br/>Online puja, store<br/>NRI pricing tier"]

    P1 --> G1 --> P2 --> G2 --> P3 --> G3 --> P4

    style P2 stroke-width:3px
```

The dates assume development starts in January 2027 with a small team (2 mobile, 2 backend, 1 designer, content editors per language).

### Success metrics

Targets are proposals, to be set against real beta data.

| Metric | Why it matters | Proposed target at end of Phase 1 |
| --- | --- | --- |
| Day-30 retention | Shows a daily habit, not a festival spike | 25% |
| Daily active / monthly active users | Shows daily bhakti use | 30% |
| Aartis played per active user per week | Core content is used | 5 |
| Biodatas and invites created per week | Creation tools pull in new users | Grows week on week |
| Installs from WhatsApp shares | Viral loop works | 30% of installs |
| Active mandals in Ganeshotsav | Community wedge works | 500 |
| Mandals that use receipts | Mandals depend on the app | 40% of active mandals |
| Crash-free sessions | Works on low-end phones | 99.5% |

## Open questions and decisions needed

- [ ] Launch region: Maharashtra first (recommended), or pan-India in Hindi from day one?
- [ ] Scope of faith: Hindu traditions only at launch, or also Jain, Sikh and Buddhist content later?
- [ ] Audio: license label recordings, commission our own, or start with user and mandal recordings?
- [ ] Panchang engine: build on an open-source astronomy library (for example Swiss Ephemeris) or license a Panchang API?
- [ ] Mobile stack: Flutter or React Native? Both support server-driven UI; the team's existing skills should decide.
- [ ] Mandal money: record-only in the MVP (recommended), or collect payments through the app from the start?
- [ ] Brand: "BappaApp" is strongly Ganesh-focused. Keep it for a Maharashtra launch, and decide whether a wider brand is needed for other regions and deities.
- [ ] Team and budget: who writes and reviews devotional content in each launch language?
- [ ] Launch date: aim for an MVP before Ganeshotsav 2027 (late August to September 2027)?

## Sources

- [Sri Mandir keeps investors hooked as digital devotion grows](https://techcrunch.com/2025/06/30/sri-mandir-keeps-investors-hooked-as-digital-devotion-grows), TechCrunch, 30 June 2025
- [9 spiritual tech startups transforming India's faith market](https://inc42.com/startups/9-spiritual-tech-startups-transforming-indias-faith-market), Inc42, 30 October 2024

Figures are company claims as reported by these outlets on those dates.
