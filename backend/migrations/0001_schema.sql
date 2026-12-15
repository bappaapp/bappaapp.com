-- Languages and UI strings (CFG-1 to CFG-6)
CREATE TABLE languages (
    code        text PRIMARY KEY,
    name        text NOT NULL,
    native_name text NOT NULL,
    script      text NOT NULL,
    status      text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'beta', 'live')),
    sort_order  int  NOT NULL DEFAULT 0,
    fallback    text REFERENCES languages (code)
);

CREATE TABLE users (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    phone      text NOT NULL UNIQUE,
    name       text,
    lang       text REFERENCES languages (code),
    region     text,
    roles      text[] NOT NULL DEFAULT '{}',
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE otp_codes (
    phone      text PRIMARY KEY,
    code_hash  text NOT NULL,
    expires_at timestamptz NOT NULL,
    attempts   int NOT NULL DEFAULT 0,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE i18n_strings (
    key        text NOT NULL,
    lang       text NOT NULL REFERENCES languages (code),
    value      text NOT NULL,
    updated_at timestamptz NOT NULL DEFAULT now(),
    updated_by uuid REFERENCES users (id),
    PRIMARY KEY (key, lang)
);

-- Versioned, scoped config documents: home layout, feature flags, forms,
-- master data (CFG-7 to CFG-12). One published version per (key, variant).
CREATE TABLE config_documents (
    id           bigserial PRIMARY KEY,
    key          text NOT NULL,
    variant      text NOT NULL DEFAULT 'default',
    version      int  NOT NULL,
    scope        jsonb NOT NULL DEFAULT '{}',
    body         jsonb NOT NULL,
    status       text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'archived')),
    created_at   timestamptz NOT NULL DEFAULT now(),
    created_by   uuid REFERENCES users (id),
    published_at timestamptz,
    UNIQUE (key, variant, version)
);
CREATE UNIQUE INDEX config_documents_one_published
    ON config_documents (key, variant) WHERE status = 'published';

-- Devotional content (M1). Text per language and kind; each has a review status.
CREATE TABLE content_items (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    slug          text NOT NULL UNIQUE,
    type          text NOT NULL,
    deity         text NOT NULL,
    original_lang text NOT NULL REFERENCES languages (code),
    audio_url     text,
    status        text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'archived')),
    sort_order    int NOT NULL DEFAULT 0,
    created_at    timestamptz NOT NULL DEFAULT now(),
    updated_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX content_items_browse ON content_items (status, type, deity);

CREATE TABLE content_texts (
    content_id    uuid NOT NULL REFERENCES content_items (id) ON DELETE CASCADE,
    lang          text NOT NULL REFERENCES languages (code),
    kind          text NOT NULL CHECK (kind IN ('title', 'original', 'transliteration', 'meaning')),
    body          text NOT NULL,
    review_status text NOT NULL DEFAULT 'draft' CHECK (review_status IN ('draft', 'reviewed', 'published')),
    PRIMARY KEY (content_id, lang, kind)
);

-- Festival and vrat dates (M2). Names come from i18n keys "festival.<key>".
CREATE TABLE festival_dates (
    festival_key text NOT NULL,
    date         date NOT NULL,
    region       text NOT NULL DEFAULT 'ALL',
    PRIMARY KEY (festival_key, date, region)
);
CREATE INDEX festival_dates_by_date ON festival_dates (date);

-- Mandals and their money records (M6). Amounts are in paise.
CREATE TABLE mandals (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name          text NOT NULL,
    kind          text NOT NULL,
    city          text NOT NULL,
    region        text NOT NULL,
    upi_id        text,
    verified      boolean NOT NULL DEFAULT false,
    public_ledger boolean NOT NULL DEFAULT false,
    next_receipt  bigint NOT NULL DEFAULT 1,
    created_by    uuid NOT NULL REFERENCES users (id),
    created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX mandals_city ON mandals (lower(city));

CREATE TABLE mandal_members (
    mandal_id uuid NOT NULL REFERENCES mandals (id) ON DELETE CASCADE,
    user_id   uuid NOT NULL REFERENCES users (id),
    role      text NOT NULL CHECK (role IN ('admin', 'treasurer', 'volunteer', 'member', 'follower')),
    joined_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (mandal_id, user_id)
);

CREATE TABLE receipts (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    mandal_id    uuid NOT NULL REFERENCES mandals (id) ON DELETE CASCADE,
    receipt_no   bigint NOT NULL,
    donor_name   text NOT NULL,
    donor_phone  text,
    amount_paise bigint NOT NULL CHECK (amount_paise > 0),
    method       text NOT NULL CHECK (method IN ('cash', 'upi')),
    note         text,
    recorded_by  uuid NOT NULL REFERENCES users (id),
    created_at   timestamptz NOT NULL DEFAULT now(),
    UNIQUE (mandal_id, receipt_no)
);

CREATE TABLE expenses (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    mandal_id    uuid NOT NULL REFERENCES mandals (id) ON DELETE CASCADE,
    amount_paise bigint NOT NULL CHECK (amount_paise > 0),
    category     text NOT NULL,
    note         text,
    recorded_by  uuid NOT NULL REFERENCES users (id),
    created_at   timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE audit_log (
    id        bigserial PRIMARY KEY,
    actor     uuid REFERENCES users (id),
    action    text NOT NULL,
    entity    text NOT NULL,
    entity_id text NOT NULL,
    detail    jsonb,
    at        timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX audit_log_at ON audit_log (at DESC);
