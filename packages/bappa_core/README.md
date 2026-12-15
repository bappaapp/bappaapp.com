# bappa_core

Shared by `apps/mobile` and `apps/admin`:

- `ApiClient` / `BappaApi`: typed calls to the Go backend.
- Models for languages, bootstrap config, content, mandals and admin documents.
- `Strings`: UI string lookup with `{var}` substitution, `.one` / `.other` plurals, and the key itself as a visible fallback.

Run tests with `dart test` from this folder.
