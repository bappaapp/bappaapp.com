# Data

What the app shows, kept as JSON files so it can be edited, reviewed and
versioned like code, and uploaded with one command (no migrations).

```
data/
  content/                    the library (the app's middle tab)
    <shelf>/                  aarti, stotra, mantra, remedy (the item's type)
      <category>/             a deity (ganesh, swami_samarth, ...) or a topic (cold_cough, ...)
        <slug>.json           one item
  art/
    gods/                     the picture library: original PNGs, each with a JSON sidecar
    faces.json                hand-set head crops for story circles
  config/
    master.library.json       the shelves and their categories: order, icons, colours
    master.darshan.json       the darshan deity of each weekday and festival, with pictures
  strings/
    library.json              names shown in the app: shelves, categories, deities
```

## Adding a category

For example Swami Samarth on the aarti shelf:

1. In `config/master.library.json`, add `{"key": "swami_samarth", "name_key": "deity.swami_samarth"}` to the shelf's `categories`, in the place it should appear.
2. In `strings/library.json`, add `"deity.swami_samarth"` with its name in `en`, `hi` and `mr`.
3. Put its items in `content/aarti/swami_samarth/`.

A category with no published items stays hidden in the app.

## An item

```json
{
  "slug": "ale-madh",
  "type": "remedy",
  "category": "cold_cough",
  "deity": "",
  "original_lang": "mr",
  "status": "published",
  "sort_order": 2,
  "title": {
    "mr": "आले आणि मध",
    "en": "Ginger and honey"
  },
  "original": {
    "mr": [
      "अर्धा चमचा आल्याचा रस एक चमचा मधात मिसळा.",
      "",
      "..."
    ]
  }
}
```

- **Fields:**
  - `slug` is also the file name, and `type` and `category` are also the folders.
  - `deity` can be empty.
  - `status` is `draft`, `published` or `archived`.
  - `sort_order`: smaller numbers come first.
- **Texts:**
  - `title` gives a string per language.
  - `original` is the text in its own language and script. `transliteration` and `meaning` are optional. Each gives a list of lines per language, with `""` for the blank line between stanzas.
  - To give Hindi readers the meaning, add `"hi"` under `meaning`, and so on for other languages.
- **Status:** texts follow the item's status. A `published` item is live and a `draft` one is hidden.

## Commands

Run these from the repo root.

| Command | What it does |
| --- | --- |
| `make data-check` | Lists what differs from the API. Uploads nothing. |
| `make data-push` | Uploads what changed (strings, then config, then content) and skips the rest. A changed config file becomes a new version and is published. |
| `make data-pull` | Overwrites the files with what the API has. |

They use the local API (`make api`) unless `API=` says otherwise.

### Production

Get a token on the server. It is valid for 7 days, and the account with
that email gets the admin role (the same account you log in to with Google):

```
export BAPPA_TOKEN=$(make -s prod-token SSH=<user>@<server> EMAIL=<your gmail>)
make data-check API=https://bappaapp.com
make data-push API=https://bappaapp.com
```

Keep the token to yourself: it can change anything in the admin API.

## Pictures

The library in `art/gods` is not uploaded. `make art` builds what bappaapp.com
serves from it into `apps/mobile/web/art/` (shipped with the web build):
`<name>.webp` and, for figures, `<name>-face.webp` for the story circles. If a
circle crops the head badly, set the crop in `art/faces.json` and run
`make art` again.

Use a picture by its URL, `https://bappaapp.com/art/<name>.webp`: a deity's
`image_url` and `scene_url` in `master.darshan.json`, a sant's `image_url`,
or a story's `image` and `scene`. A `katha` story needs a title and an image:

```json
{
  "kind": "katha",
  "title": {"mr": "एकलव्याची गुरुभक्ती", "hi": "...", "en": "..."},
  "image": "https://bappaapp.com/art/ekalavya-archer.webp",
  "scene": "https://bappaapp.com/art/scene-danda-forest.webp",
  "text": {"mr": "...", "hi": "...", "en": "..."}
}
```
