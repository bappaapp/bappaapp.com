-- Launch languages: Marathi, Hindi, English. Missing keys fall back to Hindi, then English.
INSERT INTO languages (code, name, native_name, script, status, sort_order, fallback) VALUES
    ('en', 'English', 'English', 'Latn', 'live', 3, NULL),
    ('hi', 'Hindi',   'हिन्दी',   'Deva', 'live', 2, 'en'),
    ('mr', 'Marathi', 'मराठी',   'Deva', 'live', 1, 'hi');

INSERT INTO i18n_strings (key, lang, value) VALUES
    ('app.name', 'en', 'BappaApp'),
    ('app.name', 'hi', 'बप्पा ऐप'),
    ('app.name', 'mr', 'बाप्पा ॲप'),
    ('onboarding.choose_language', 'en', 'Choose your language'),
    ('onboarding.choose_language', 'hi', 'अपनी भाषा चुनें'),
    ('onboarding.choose_language', 'mr', 'तुमची भाषा निवडा'),
    ('common.continue', 'en', 'Continue'),
    ('common.continue', 'hi', 'आगे बढ़ें'),
    ('common.continue', 'mr', 'पुढे चला'),
    ('common.retry', 'en', 'Try again'),
    ('common.retry', 'hi', 'फिर से कोशिश करें'),
    ('common.retry', 'mr', 'पुन्हा प्रयत्न करा'),
    ('common.error', 'en', 'Something went wrong'),
    ('common.error', 'hi', 'कुछ गलत हो गया'),
    ('common.error', 'mr', 'काहीतरी चुकले'),
    ('nav.home', 'en', 'Home'),
    ('nav.home', 'hi', 'होम'),
    ('nav.home', 'mr', 'मुख्यपृष्ठ'),
    ('nav.aarti', 'en', 'Aarti'),
    ('nav.aarti', 'hi', 'आरती'),
    ('nav.aarti', 'mr', 'आरती'),
    ('nav.jap', 'en', 'Naam jap'),
    ('nav.jap', 'hi', 'नाम जप'),
    ('nav.jap', 'mr', 'नामजप'),
    ('nav.mandal', 'en', 'Mandals'),
    ('nav.mandal', 'hi', 'मंडल'),
    ('nav.mandal', 'mr', 'मंडळे'),
    ('home.title', 'en', 'Today''s darshan'),
    ('home.title', 'hi', 'आज के दर्शन'),
    ('home.title', 'mr', 'आजचे दर्शन'),
    ('home.aarti_of_day', 'en', 'Aarti of the day'),
    ('home.aarti_of_day', 'hi', 'आज की आरती'),
    ('home.aarti_of_day', 'mr', 'आजची आरती'),
    ('home.create', 'en', 'Create'),
    ('home.create', 'hi', 'बनाएँ'),
    ('home.create', 'mr', 'तयार करा'),
    ('create.biodata', 'en', 'Biodata'),
    ('create.biodata', 'hi', 'बायोडाटा'),
    ('create.biodata', 'mr', 'बायोडाटा'),
    ('create.invite', 'en', 'Invitation'),
    ('create.invite', 'hi', 'निमंत्रण'),
    ('create.invite', 'mr', 'निमंत्रण'),
    ('create.greeting', 'en', 'Greeting'),
    ('create.greeting', 'hi', 'शुभकामना'),
    ('create.greeting', 'mr', 'शुभेच्छा'),
    ('create.coming_soon', 'en', 'Coming soon'),
    ('create.coming_soon', 'hi', 'जल्द आ रहा है'),
    ('create.coming_soon', 'mr', 'लवकरच येत आहे'),
    ('aarti.list_title', 'en', 'Aartis and stotras'),
    ('aarti.list_title', 'hi', 'आरती और स्तोत्र'),
    ('aarti.list_title', 'mr', 'आरत्या आणि स्तोत्रे'),
    ('aarti.transliteration', 'en', 'Transliteration'),
    ('aarti.transliteration', 'hi', 'लिप्यंतरण'),
    ('aarti.transliteration', 'mr', 'लिप्यंतर'),
    ('aarti.meaning', 'en', 'Meaning'),
    ('aarti.meaning', 'hi', 'अर्थ'),
    ('aarti.meaning', 'mr', 'अर्थ'),
    ('jap.today', 'en', '{count} jap today'),
    ('jap.today', 'hi', 'आज {count} जप'),
    ('jap.today', 'mr', 'आज {count} जप'),
    ('jap.malas.one', 'en', '{count} mala'),
    ('jap.malas.other', 'en', '{count} malas'),
    ('jap.malas.other', 'hi', '{count} माला'),
    ('jap.malas.other', 'mr', '{count} माळा'),
    ('jap.reset', 'en', 'Reset'),
    ('jap.reset', 'hi', 'शून्य करें'),
    ('jap.reset', 'mr', 'शून्य करा'),
    ('mandal.list_title', 'en', 'Mandals'),
    ('mandal.list_title', 'hi', 'मंडल'),
    ('mandal.list_title', 'mr', 'मंडळे'),
    ('mandal.empty', 'en', 'No mandals yet'),
    ('mandal.empty', 'hi', 'अभी कोई मंडल नहीं'),
    ('mandal.empty', 'mr', 'अजून मंडळे नाहीत'),
    ('deity.ganesh', 'en', 'Ganesh'),
    ('deity.ganesh', 'hi', 'गणेश'),
    ('deity.ganesh', 'mr', 'गणपती'),
    ('deity.shiv', 'en', 'Shiv'),
    ('deity.shiv', 'hi', 'शिव'),
    ('deity.shiv', 'mr', 'शिव'),
    ('deity.vitthal', 'en', 'Vitthal'),
    ('deity.vitthal', 'hi', 'विट्ठल'),
    ('deity.vitthal', 'mr', 'विठ्ठल'),
    ('deity.hanuman', 'en', 'Hanuman'),
    ('deity.hanuman', 'hi', 'हनुमान'),
    ('deity.hanuman', 'mr', 'हनुमान'),
    ('deity.devi', 'en', 'Devi'),
    ('deity.devi', 'hi', 'देवी'),
    ('deity.devi', 'mr', 'देवी');

INSERT INTO config_documents (key, variant, version, scope, body, status, published_at) VALUES
('home_layout', 'default', 1, '{}', '{
  "sections": [
    {"id": "welcome", "type": "banner", "props": {"title_key": "home.title"}},
    {"id": "aotd", "type": "aarti_of_day", "props": {"content_slug": "sukhkarta-dukhharta"}},
    {"id": "create", "type": "create_shortcuts", "props": {"items": ["biodata", "invite", "greeting"]}},
    {"id": "jap", "type": "jap_card", "props": {"mantra": "ॐ गं गणपतये नमः", "target": 108}},
    {"id": "mandals", "type": "mandal_feed", "flag": "mandal", "props": {"limit": 5}}
  ]
}', 'published', now()),
('feature_flags', 'default', 1, '{}', '{
  "flags": {
    "mandal":  {"enabled": true},
    "biodata": {"enabled": true},
    "ai_assistant": {"enabled": false}
  }
}', 'published', now()),
('master.deities', 'default', 1, '{}', '{
  "items": [
    {"key": "ganesh",  "name_key": "deity.ganesh",  "days": ["tue", "wed"]},
    {"key": "shiv",    "name_key": "deity.shiv",    "days": ["mon"]},
    {"key": "vitthal", "name_key": "deity.vitthal", "days": ["thu"]},
    {"key": "hanuman", "name_key": "deity.hanuman", "days": ["tue", "sat"]},
    {"key": "devi",    "name_key": "deity.devi",    "days": ["fri"]}
  ]
}', 'published', now()),
('form.biodata', 'default', 1, '{}', '{
  "fields": [
    {"id": "full_name", "type": "text", "label_key": "biodata.full_name", "required": true},
    {"id": "birth_date", "type": "date", "label_key": "biodata.birth_date", "required": true},
    {"id": "birth_time", "type": "time", "label_key": "biodata.birth_time"},
    {"id": "birth_place", "type": "text", "label_key": "biodata.birth_place"},
    {"id": "height_cm", "type": "number", "label_key": "biodata.height"},
    {"id": "education", "type": "text", "label_key": "biodata.education"},
    {"id": "occupation", "type": "text", "label_key": "biodata.occupation"},
    {"id": "gotra", "type": "text", "label_key": "biodata.gotra"},
    {"id": "rashi", "type": "select", "label_key": "biodata.rashi", "options_key": "master.rashi"},
    {"id": "kul_devta", "type": "text", "label_key": "biodata.kul_devta"},
    {"id": "father_name", "type": "text", "label_key": "biodata.father_name"},
    {"id": "mother_name", "type": "text", "label_key": "biodata.mother_name"},
    {"id": "contact_phone", "type": "phone", "label_key": "biodata.contact_phone", "required": true}
  ]
}', 'published', now());

-- Sample aarti. The lyrics (Samarth Ramdas, 17th century) are in the public domain.
WITH item AS (
    INSERT INTO content_items (slug, type, deity, original_lang, status, sort_order)
    VALUES ('sukhkarta-dukhharta', 'aarti', 'ganesh', 'mr', 'published', 1)
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'published' FROM item, (VALUES
    ('mr', 'title', 'सुखकर्ता दुःखहर्ता'),
    ('hi', 'title', 'सुखकर्ता दुःखहर्ता'),
    ('en', 'title', 'Sukhkarta Dukhharta'),
    ('mr', 'original', E'सुखकर्ता दुःखहर्ता वार्ता विघ्नाची।\nनुरवी पुरवी प्रेम कृपा जयाची।\nसर्वांगी सुंदर उटी शेंदुराची।\nकंठी झळके माळ मुक्ताफळांची॥\n\nजय देव जय देव जय मंगलमूर्ती।\nदर्शनमात्रे मनकामना पुरती॥'),
    ('en', 'transliteration', E'Sukhakartā dukhahartā vārtā vighnāchī\nNuravī puravī prem kṛpā jayāchī\nSarvāṅgī sundar uṭī shendurāchī\nKaṇṭhī jhaḷake māḷ muktāphaḷāñchī\n\nJay dev jay dev jay maṅgalamūrtī\nDarshanamātre manakāmanā puratī'),
    ('en', 'meaning', E'He brings joy and removes sorrow, and takes away every obstacle. His grace gives love in plenty. His whole body glows with vermilion paste, and a necklace of pearls shines at his neck.\n\nVictory to you, O auspicious one: just seeing you fulfils the wishes of the heart.')
) AS t(lang, kind, body);
