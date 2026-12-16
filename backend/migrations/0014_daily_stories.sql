-- Daily stories (suvichar, motivation, a sant's abhang), one set per
-- calendar day so they come round again each year. The content itself
-- lives in data/stories and goes up with `make data-push`.

CREATE TABLE daily_stories (
    day        text PRIMARY KEY CHECK (day ~ '^(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'),
    stories    jsonb NOT NULL,
    status     text NOT NULL DEFAULT 'published' CHECK (status IN ('draft', 'published')),
    updated_at timestamptz NOT NULL DEFAULT now(),
    updated_by uuid REFERENCES users (id)
);
