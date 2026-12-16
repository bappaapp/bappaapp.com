# Data

Content the app shows, kept as files so it can be edited, reviewed and
versioned like code, and uploaded with one command.

```
data/
  content/                  the library (the app's middle tab)
    <shelf>/                aarti, stotra, mantra, remedy, ... (the item's type)
      <category>/           a deity (ganesh, shiv, ...) or a topic (cold_cough, ...)
        <slug>.md           one item
```

Shelves and categories themselves (names, colours, icons, order) are the
`master.library` config, so a new shelf or category needs an entry there
too. Items without a category go in a `general` folder.

## An item

```
---
slug: ale-madh
type: remedy
category: cold_cough
deity:
original_lang: mr
status: published
sort_order: 2
---

### title mr
आले आणि मध

### title en
Ginger and honey

### original mr
अर्धा चमचा आल्याचा रस एक चमचा मधात मिसळा.
...
```

- **Header:** `slug` (also the file name), `type` and `category` (also the folders), `deity` (optional), `original_lang`, `status` (`draft`, `published` or `archived`) and `sort_order` (smaller comes first).
- **Sections:** each `### <kind> <lang>` section is one text. The kinds are `title`, `original` (the text in its own language and script), `transliteration` and `meaning`. To give Hindi readers the meaning, add a `### meaning hi` section, and so on for other languages.
- **Status:** texts follow the item's status. A `published` item is live and a `draft` one is hidden.

## Commands

Run these from the repo root.

| Command | What it does |
| --- | --- |
| `make content-check` | Lists the files that differ from the API. Uploads nothing. |
| `make content-push` | Uploads the files that changed and skips the rest. |
| `make content-pull` | Overwrites the files with what the API has, for example after edits in the admin. |

They use the local API (`make api`) unless `API=` says otherwise.

### Production

Production has no SMS login yet, so get a token on the server. It is valid
for 7 days, and the account gets the admin role:

```
export BAPPA_TOKEN=$(make -s prod-token SSH=<user>@<server> PHONE=+91XXXXXXXXXX)
make content-check API=https://bappaapp.com
make content-push API=https://bappaapp.com
```

Keep the token to yourself: it can change anything in the admin API.
