-- Login is with Google only. Users are found by their Google account (sub)
-- and email; phone numbers stay on older accounts but no longer log in.

ALTER TABLE users ALTER COLUMN phone DROP NOT NULL;
ALTER TABLE users ADD COLUMN email text;
ALTER TABLE users ADD COLUMN google_sub text UNIQUE;
CREATE UNIQUE INDEX users_email ON users (lower(email)) WHERE email IS NOT NULL;

DROP TABLE otp_codes;
