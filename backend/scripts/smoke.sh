#!/usr/bin/env bash
# End-to-end check against a running dev API (APP_ENV=dev, which has the
# email login /v1/auth/dev). Usage: scripts/smoke.sh [base_url] [admin_email]
set -euo pipefail
API=${1:-http://localhost:8080}
ADMIN_EMAIL=${2:-admin@bappaapp.local}
USER_EMAIL=smoke-user@bappaapp.local
pass=0
check() { # name, expected, actual
  if [[ "$2" == "$3" ]]; then pass=$((pass + 1)); echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; exit 1; fi
}
status() { curl -s -o /dev/null -w '%{http_code}' "$@"; }

check "health" ok "$(curl -s "$API/healthz" | jq -r .status)"
check "live languages" "mr,hi,en" "$(curl -s "$API/v1/languages" | jq -r '[.languages[].code] | join(",")')"

bundle=$(curl -s "$API/v1/i18n/mr")
check "marathi string" "आजचे दर्शन" "$(jq -r '.strings["home.title"]' <<<"$bundle")"
check "fallback chain" "mr,hi,en" "$(jq -r '.chain | join(",")' <<<"$bundle")"
check "marathi falls back to english" '{count} mala' "$(jq -r '.strings["jap.malas.one"]' <<<"$bundle")"
etag=$(curl -s -D - -o /dev/null "$API/v1/i18n/mr" | awk 'tolower($1)=="etag:" {print $2}' | tr -d '\r')
check "bundle etag 304" 304 "$(status -H "If-None-Match: $etag" "$API/v1/i18n/mr")"
check "unknown language 404" 404 "$(status "$API/v1/i18n/xx")"

boot=$(curl -s "$API/v1/bootstrap?lang=mr&region=MH&app_version=1.0.0")
check "bootstrap sections" "darshan,aarti_of_day,create_shortcuts,jap_card,mandal_feed" \
  "$(jq -r '[.home.sections[].type] | join(",")' <<<"$boot")"
check "bootstrap flag" true "$(jq -r .flags.mandal <<<"$boot")"
check "bootstrap deities" 5 "$(jq -r '.master.deities.items | length' <<<"$boot")"
check "biodata form" full_name "$(curl -s "$API/v1/forms/biodata" | jq -r '.schema.fields[0].id')"
check "card occasions" "6,4" \
  "$(jq -r '[(.master.cards.occasions | map(select(.kind=="greeting")) | length), (.master.cards.occasions | map(select(.kind=="invite")) | length)] | join(",")' <<<"$boot")"
check "card designs, modern first" "13,aurora" \
  "$(jq -r '[(.master.cards.designs | length), .master.cards.designs[0].layout] | join(",")' <<<"$boot")"
check "darshan on a monday is shiv" "shiv,mon,ॐ नमः शिवाय" \
  "$(curl -s "$API/v1/darshan?date=2026-12-14&region=MH" | jq -r '[.deity.key, .weekday, .deity.mantra] | join(",")')"
check "darshan on a tuesday is ganpati, with aarti" "ganesh,sukhkarta-dukhharta" \
  "$(curl -s "$API/v1/darshan?date=2026-12-15" | jq -r '[.deity.key, .deity.aarti] | join(",")')"
check "a festival takes over the weekday" "datta,datta_jayanti" \
  "$(curl -s "$API/v1/darshan?date=2026-12-23" | jq -r '[.deity.key, .festival] | join(",")')"
check "a published aarti is linked from the darshan" "devi,durge-durghat-bhari" \
  "$(curl -s "$API/v1/darshan?date=2027-10-03" | jq -r '[.deity.key, (.deity.aarti // "")] | join(",")')"
check "darshan for today" true "$(curl -s "$API/v1/darshan" | jq '.date | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$")')"
check "darshan rejects a bad date" 400 "$(status "$API/v1/darshan?date=14-12-2026")"
check "darshan meaning in marathi" "सर्व विघ्ने दूर करणाऱ्या गणपतीला नमस्कार." "$(jq -r '.strings["darshan.meaning.ganesh"]' <<<"$bundle")"
check "card invite form" "host_names" "$(curl -s "$API/v1/forms/card_invite" | jq -r '.schema.fields[0].id')"
check "card title in marathi" "दिवाळीच्या हार्दिक शुभेच्छा" "$(jq -r '.strings["card.title.diwali"]' <<<"$bundle")"

check "library shelves" "aarti,stotra,mantra,remedy" "$(curl -s "$API/v1/library?lang=mr" | jq -r '[.shelves[].key] | join(",")')"
check "library counts published items" "aarti:6:ganesh=1,shiv=1,vitthal=1,datta=1,devi=1,hanuman=1" \
  "$(curl -s "$API/v1/library" | jq -r '.shelves[0] | "\(.key):\(.count):" + ([.categories[] | select(.count > 0) | "\(.key)=\(.count)"] | join(","))')"
check "content by category" "sukhkarta-dukhharta" "$(curl -s "$API/v1/content?type=aarti&category=ganesh&lang=mr" | jq -r '[.items[].slug] | join(",")')"
check "content list" "Sukhkarta Dukhharta" "$(curl -s "$API/v1/content?type=aarti&lang=en" | jq -r '.items[0].title')"
aarti=$(curl -s "$API/v1/content/sukhkarta-dukhharta?lang=en")
check "content transliteration" true "$(jq -r '.transliteration | startswith("Sukhakartā")' <<<"$aarti")"
check "content original is marathi" true "$(jq -r '.original | startswith("सुखकर्ता")' <<<"$aarti")"

check "admin api needs login" 401 "$(status "$API/admin/v1/config")"
login() {
  curl -s -X POST "$API/v1/auth/dev" -d "{\"email\":\"$1\"}" | jq -r .token
}
check "otp login is gone" 404 "$(status -X POST "$API/v1/auth/otp/request" -d '{"phone":"+919822222222"}')"
google=$(status -X POST "$API/v1/auth/google" -d '{"id_token":"x.y.z"}')
check "a bad google token is refused (401, or 503 with google off)" true "$([[ $google == 401 || $google == 503 ]] && echo true || echo "$google")"
check "dev login is offered" true "$(curl -s "$API/v1/auth/providers" | jq -r .dev_login)"
ADMIN=$(login "$ADMIN_EMAIL")
USER=$(login "$USER_EMAIL")
check "me" "$USER_EMAIL" "$(curl -s -H "Authorization: Bearer $USER" "$API/v1/me" | jq -r .email)"
check "normal user is not admin" 403 "$(status -H "Authorization: Bearer $USER" "$API/admin/v1/config")"

# Config: new home layout draft, publish, check app sees it, roll back.
A=(-H "Authorization: Bearer $ADMIN" -H 'Content-Type: application/json')
live=$(curl -s "${A[@]}" "$API/admin/v1/config/home_layout/default" | jq -r '.versions[] | select(.status=="published") | .version')
v=$(curl -s "${A[@]}" -X POST "$API/admin/v1/config/home_layout/default" \
  -d '{"scope":{},"body":{"sections":[{"id":"welcome","type":"banner","props":{"title_key":"home.title"}}]}}' | jq -r .version)
check "draft not live yet" 5 "$(curl -s "$API/v1/bootstrap?lang=mr" | jq '.home.sections | length')"
curl -s "${A[@]}" -X POST "$API/admin/v1/config/home_layout/default/versions/$v/publish" >/dev/null
check "published layout live" 1 "$(curl -s "$API/v1/bootstrap?lang=mr" | jq '.home.sections | length')"
curl -s "${A[@]}" -X POST "$API/admin/v1/config/home_layout/default/versions/$live/publish" >/dev/null
check "rollback to the live layout" 5 "$(curl -s "$API/v1/bootstrap?lang=mr" | jq '.home.sections | length')"
check "invalid flags rejected" 422 "$(status "${A[@]}" -X POST "$API/admin/v1/config/feature_flags/default" \
  -d '{"scope":{},"body":{"flags":{"x":{"enabled":true,"rollout_percent":500}}}}')"

# Strings: add a key in Marathi and see the bundle pick it up.
curl -s "${A[@]}" -X PUT "$API/admin/v1/i18n/mr/smoke.test" -d '{"value":"चाचणी"}' >/dev/null
check "admin string edit" "चाचणी" "$(curl -s "$API/v1/i18n/mr" | jq -r '.strings["smoke.test"]')"
curl -s "${A[@]}" -X PUT "$API/admin/v1/i18n/mr/smoke.test" -d '{"value":""}' >/dev/null

# Mandal: create, add receipt and expense, check ledger and access rules.
U=(-H "Authorization: Bearer $USER" -H 'Content-Type: application/json')
mandal=$(curl -s "${U[@]}" -X POST "$API/v1/mandals" \
  -d '{"name":"Smoke Test Ganeshotsav Mandal","kind":"ganeshotsav","city":"Pune","region":"MH","upi_id":"smoke@upi"}' | jq -r .id)
r1=$(curl -s "${U[@]}" -X POST "$API/v1/mandals/$mandal/receipts" -d '{"donor_name":"Ramesh","amount_paise":110100,"method":"upi"}' | jq -r .receipt_no)
r2=$(curl -s "${U[@]}" -X POST "$API/v1/mandals/$mandal/receipts" -d '{"donor_name":"Sita","amount_paise":50000,"method":"cash"}' | jq -r .receipt_no)
check "receipt numbers" "1,2" "$r1,$r2"
curl -s "${U[@]}" -X POST "$API/v1/mandals/$mandal/expenses" -d '{"category":"decoration","amount_paise":30000}' >/dev/null
check "ledger balance" 130100 "$(curl -s "${U[@]}" "$API/v1/mandals/$mandal/ledger" | jq .balance_paise)"
check "outsider cannot add receipts" 403 "$(status "${A[@]}" -X POST "$API/v1/mandals/$mandal/receipts" -d '{"donor_name":"X","amount_paise":100,"method":"cash"}')"
check "private ledger needs login" 401 "$(status "$API/v1/mandals/$mandal/ledger")"
check "audit log" true "$(curl -s "${A[@]}" "$API/admin/v1/audit?limit=50" | jq '[.entries[].action] | index("mandal.receipt") != null')"

# Biodata: create, validation, premium designs, privacy, photo, delete.
bd='{"field_set":"marathi","template":"classic_saffron","header":"kuldevta","lang":"mr","second_lang":"en",
  "data":{"full_name":"स्मोक टेस्ट","birth_date":"1998-04-12","rashi":"meen","kul_devta":"खंडोबा","contact_phone":"+919811111111"}}'
created=$(curl -s "${U[@]}" -X POST "$API/v1/biodatas" -d "$bd")
bid=$(jq -r .id <<<"$created")
check "biodata created" "स्मोक टेस्ट" "$(jq -r .data.full_name <<<"$created")"
bad=$(curl -s "${U[@]}" -X POST "$API/v1/biodatas" \
  -d '{"field_set":"general","template":"classic_saffron","header":"ganesh","lang":"mr","data":{"birth_date":"31-12-1999","rashi":"pluto"}}')
check "biodata field errors" "invalid,required,invalid,required" \
  "$(jq -r '[.fields.birth_date, .fields.full_name, .fields.rashi, .fields.contact_phone] | join(",")' <<<"$bad")"
draft=$(curl -s "${U[@]}" -X POST "$API/v1/biodatas" \
  -d '{"field_set":"general","template":"classic_saffron","header":"ganesh","lang":"mr","status":"draft","data":{"education":"B.Com"}}')
check "half-filled draft saves" "draft,B.Com" "$(jq -r '[.status, .data.education] | join(",")' <<<"$draft")"
check "draft still checks values" 422 "$(status "${U[@]}" -X POST "$API/v1/biodatas" \
  -d '{"field_set":"general","template":"classic_saffron","header":"ganesh","lang":"mr","status":"draft","data":{"birth_date":"31-12-1999"}}')"
curl -s "${U[@]}" -X DELETE "$API/v1/biodatas/$(jq -r .id <<<"$draft")" >/dev/null
check "premium design blocked" 403 "$(status "${U[@]}" -X POST "$API/v1/biodatas" \
  -d '{"field_set":"general","template":"classic_maroon","header":"ganesh","lang":"mr","data":{"full_name":"x","birth_date":"1999-01-01","contact_phone":"+919811111111"}}')"
check "other user cannot see biodata" 404 "$(status "${A[@]}" "$API/v1/biodatas/$bid")"
check "biodata needs login" 401 "$(status "$API/v1/biodatas")"
png=$(mktemp); echo 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==' | base64 -d >"$png"
check "photo upload" 200 "$(status -H "Authorization: Bearer $USER" -X PUT --data-binary "@$png" "$API/v1/biodatas/$bid/photo")"
check "photo download" image/png "$(curl -s -o /dev/null -w '%{content_type}' -H "Authorization: Bearer $USER" "$API/v1/biodatas/$bid/photo")"
check "non-image rejected" 415 "$(status -H "Authorization: Bearer $USER" -X PUT --data-binary 'hello' "$API/v1/biodatas/$bid/photo")"
rm -f "$png"
check "list shows photo flag" true "$(curl -s "${U[@]}" "$API/v1/biodatas" | jq --arg id "$bid" '.biodatas[] | select(.id == $id) | .has_photo')"
check "biodata delete" 204 "$(status "${U[@]}" -X DELETE "$API/v1/biodatas/$bid")"
check "deleted biodata gone" 404 "$(status "${U[@]}" "$API/v1/biodatas/$bid")"

echo "all $pass checks passed"
