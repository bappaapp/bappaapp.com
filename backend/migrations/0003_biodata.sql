-- Biodata maker (M4): private biodatas, their photos, forms, designs and strings.
CREATE TABLE biodatas (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      uuid NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    field_set    text NOT NULL,
    template_key text NOT NULL,
    header       text NOT NULL,
    lang         text NOT NULL REFERENCES languages (code),
    second_lang  text REFERENCES languages (code),
    data         jsonb NOT NULL DEFAULT '{}',
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX biodatas_by_user ON biodatas (user_id, updated_at DESC);

-- Photos live in Postgres for the MVP; move to object storage when volume grows.
CREATE TABLE biodata_photos (
    biodata_id   uuid PRIMARY KEY REFERENCES biodatas (id) ON DELETE CASCADE,
    content_type text NOT NULL,
    bytes        bytea NOT NULL,
    updated_at   timestamptz NOT NULL DEFAULT now()
);

-- Version 2 of the general form adds sections and inline options.
UPDATE config_documents SET status = 'archived' WHERE key = 'form.biodata' AND status = 'published';
INSERT INTO config_documents (key, variant, version, scope, body, status, published_at) VALUES
('form.biodata', 'default', 2, '{}', '{
  "fields": [
    {
      "id": "full_name",
      "type": "text",
      "label_key": "biodata.full_name",
      "section_key": "biodata.section.personal",
      "required": true,
      "max_length": 80
    },
    {
      "id": "birth_date",
      "type": "date",
      "label_key": "biodata.birth_date",
      "section_key": "biodata.section.personal",
      "required": true
    },
    {
      "id": "birth_time",
      "type": "time",
      "label_key": "biodata.birth_time",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "birth_place",
      "type": "text",
      "label_key": "biodata.birth_place",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "height_cm",
      "type": "number",
      "label_key": "biodata.height",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "blood_group",
      "type": "select",
      "label_key": "biodata.blood_group",
      "section_key": "biodata.section.personal",
      "options": [
        "A+",
        "A-",
        "B+",
        "B-",
        "AB+",
        "AB-",
        "O+",
        "O-"
      ]
    },
    {
      "id": "education",
      "type": "text",
      "label_key": "biodata.education",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "occupation",
      "type": "text",
      "label_key": "biodata.occupation",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "income",
      "type": "text",
      "label_key": "biodata.income",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "rashi",
      "type": "select",
      "label_key": "biodata.rashi",
      "section_key": "biodata.section.horoscope",
      "options": [
        "mesh",
        "vrishabh",
        "mithun",
        "kark",
        "simha",
        "kanya",
        "tula",
        "vrishchik",
        "dhanu",
        "makar",
        "kumbh",
        "meen"
      ],
      "option_label_prefix": "rashi"
    },
    {
      "id": "nakshatra",
      "type": "text",
      "label_key": "biodata.nakshatra",
      "section_key": "biodata.section.horoscope"
    },
    {
      "id": "gotra",
      "type": "text",
      "label_key": "biodata.gotra",
      "section_key": "biodata.section.horoscope"
    },
    {
      "id": "kul_devta",
      "type": "text",
      "label_key": "biodata.kul_devta",
      "section_key": "biodata.section.horoscope"
    },
    {
      "id": "nadi",
      "type": "select",
      "label_key": "biodata.nadi",
      "section_key": "biodata.section.horoscope",
      "options": [
        "adi",
        "madhya",
        "antya"
      ],
      "option_label_prefix": "nadi"
    },
    {
      "id": "gan",
      "type": "select",
      "label_key": "biodata.gan",
      "section_key": "biodata.section.horoscope",
      "options": [
        "dev",
        "manushya",
        "rakshas"
      ],
      "option_label_prefix": "gan"
    },
    {
      "id": "father_name",
      "type": "text",
      "label_key": "biodata.father_name",
      "section_key": "biodata.section.family"
    },
    {
      "id": "father_occupation",
      "type": "text",
      "label_key": "biodata.father_occupation",
      "section_key": "biodata.section.family"
    },
    {
      "id": "mother_name",
      "type": "text",
      "label_key": "biodata.mother_name",
      "section_key": "biodata.section.family"
    },
    {
      "id": "siblings",
      "type": "textarea",
      "label_key": "biodata.siblings",
      "section_key": "biodata.section.family",
      "max_length": 300
    },
    {
      "id": "native_place",
      "type": "text",
      "label_key": "biodata.native_place",
      "section_key": "biodata.section.family"
    },
    {
      "id": "about_me",
      "type": "textarea",
      "label_key": "biodata.about_me",
      "section_key": "biodata.section.about",
      "max_length": 500
    },
    {
      "id": "expectations",
      "type": "textarea",
      "label_key": "biodata.expectations",
      "section_key": "biodata.section.about",
      "max_length": 500
    },
    {
      "id": "contact_name",
      "type": "text",
      "label_key": "biodata.contact_name",
      "section_key": "biodata.section.contact"
    },
    {
      "id": "contact_phone",
      "type": "phone",
      "label_key": "biodata.contact_phone",
      "section_key": "biodata.section.contact",
      "required": true
    },
    {
      "id": "address",
      "type": "textarea",
      "label_key": "biodata.address",
      "section_key": "biodata.section.contact",
      "max_length": 300
    }
  ]
}', 'published', now()),
('form.biodata_marathi', 'default', 1, '{}', '{
  "fields": [
    {
      "id": "full_name",
      "type": "text",
      "label_key": "biodata.full_name",
      "section_key": "biodata.section.personal",
      "required": true,
      "max_length": 80
    },
    {
      "id": "birth_date",
      "type": "date",
      "label_key": "biodata.birth_date",
      "section_key": "biodata.section.personal",
      "required": true
    },
    {
      "id": "birth_time",
      "type": "time",
      "label_key": "biodata.birth_time",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "birth_place",
      "type": "text",
      "label_key": "biodata.birth_place",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "height_cm",
      "type": "number",
      "label_key": "biodata.height",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "blood_group",
      "type": "select",
      "label_key": "biodata.blood_group",
      "section_key": "biodata.section.personal",
      "options": [
        "A+",
        "A-",
        "B+",
        "B-",
        "AB+",
        "AB-",
        "O+",
        "O-"
      ]
    },
    {
      "id": "education",
      "type": "text",
      "label_key": "biodata.education",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "occupation",
      "type": "text",
      "label_key": "biodata.occupation",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "income",
      "type": "text",
      "label_key": "biodata.income",
      "section_key": "biodata.section.personal"
    },
    {
      "id": "rashi",
      "type": "select",
      "label_key": "biodata.rashi",
      "section_key": "biodata.section.horoscope",
      "options": [
        "mesh",
        "vrishabh",
        "mithun",
        "kark",
        "simha",
        "kanya",
        "tula",
        "vrishchik",
        "dhanu",
        "makar",
        "kumbh",
        "meen"
      ],
      "option_label_prefix": "rashi"
    },
    {
      "id": "nakshatra",
      "type": "text",
      "label_key": "biodata.nakshatra",
      "section_key": "biodata.section.horoscope"
    },
    {
      "id": "gotra",
      "type": "text",
      "label_key": "biodata.gotra",
      "section_key": "biodata.section.horoscope"
    },
    {
      "id": "kul_devta",
      "type": "text",
      "label_key": "biodata.kul_devta",
      "section_key": "biodata.section.horoscope"
    },
    {
      "id": "devak",
      "type": "text",
      "label_key": "biodata.devak",
      "section_key": "biodata.section.horoscope"
    },
    {
      "id": "nadi",
      "type": "select",
      "label_key": "biodata.nadi",
      "section_key": "biodata.section.horoscope",
      "options": [
        "adi",
        "madhya",
        "antya"
      ],
      "option_label_prefix": "nadi"
    },
    {
      "id": "gan",
      "type": "select",
      "label_key": "biodata.gan",
      "section_key": "biodata.section.horoscope",
      "options": [
        "dev",
        "manushya",
        "rakshas"
      ],
      "option_label_prefix": "gan"
    },
    {
      "id": "father_name",
      "type": "text",
      "label_key": "biodata.father_name",
      "section_key": "biodata.section.family"
    },
    {
      "id": "father_occupation",
      "type": "text",
      "label_key": "biodata.father_occupation",
      "section_key": "biodata.section.family"
    },
    {
      "id": "mother_name",
      "type": "text",
      "label_key": "biodata.mother_name",
      "section_key": "biodata.section.family"
    },
    {
      "id": "mama_name",
      "type": "text",
      "label_key": "biodata.mama_name",
      "section_key": "biodata.section.family"
    },
    {
      "id": "siblings",
      "type": "textarea",
      "label_key": "biodata.siblings",
      "section_key": "biodata.section.family",
      "max_length": 300
    },
    {
      "id": "native_place",
      "type": "text",
      "label_key": "biodata.native_place",
      "section_key": "biodata.section.family"
    },
    {
      "id": "about_me",
      "type": "textarea",
      "label_key": "biodata.about_me",
      "section_key": "biodata.section.about",
      "max_length": 500
    },
    {
      "id": "expectations",
      "type": "textarea",
      "label_key": "biodata.expectations",
      "section_key": "biodata.section.about",
      "max_length": 500
    },
    {
      "id": "contact_name",
      "type": "text",
      "label_key": "biodata.contact_name",
      "section_key": "biodata.section.contact"
    },
    {
      "id": "contact_phone",
      "type": "phone",
      "label_key": "biodata.contact_phone",
      "section_key": "biodata.section.contact",
      "required": true
    },
    {
      "id": "address",
      "type": "textarea",
      "label_key": "biodata.address",
      "section_key": "biodata.section.contact",
      "max_length": 300
    }
  ]
}', 'published', now()),
('master.biodata', 'default', 1, '{}', '{
  "field_sets": [
    {
      "key": "general",
      "form": "biodata",
      "name_key": "biodata.fieldset.general"
    },
    {
      "key": "marathi",
      "form": "biodata_marathi",
      "name_key": "biodata.fieldset.marathi"
    }
  ],
  "templates": [
    {
      "key": "classic_saffron",
      "layout": "classic",
      "name_key": "biodata.template.classic_saffron",
      "colors": {
        "primary": "#C2410C",
        "accent": "#F59E0B",
        "background": "#FFF8EE",
        "text": "#3B1F0B"
      }
    },
    {
      "key": "modern_blue",
      "layout": "modern",
      "name_key": "biodata.template.modern_blue",
      "colors": {
        "primary": "#1E3A8A",
        "accent": "#60A5FA",
        "background": "#FFFFFF",
        "text": "#111827"
      }
    },
    {
      "key": "minimal_green",
      "layout": "minimal",
      "name_key": "biodata.template.minimal_green",
      "colors": {
        "primary": "#166534",
        "accent": "#86EFAC",
        "background": "#FFFFFF",
        "text": "#14211A"
      }
    },
    {
      "key": "modern_rose",
      "layout": "modern",
      "name_key": "biodata.template.modern_rose",
      "colors": {
        "primary": "#9D174D",
        "accent": "#F9A8D4",
        "background": "#FFFFFF",
        "text": "#1F1020"
      }
    },
    {
      "key": "classic_maroon",
      "layout": "classic",
      "name_key": "biodata.template.classic_maroon",
      "premium": true,
      "colors": {
        "primary": "#7F1D1D",
        "accent": "#D4A017",
        "background": "#FFFBF2",
        "text": "#2B1010"
      }
    },
    {
      "key": "minimal_gold",
      "layout": "minimal",
      "name_key": "biodata.template.minimal_gold",
      "premium": true,
      "colors": {
        "primary": "#8A6D1D",
        "accent": "#E8C766",
        "background": "#FFFDF6",
        "text": "#2A2210"
      }
    }
  ],
  "headers": [
    {
      "key": "ganesh",
      "label_key": "biodata.header_option.ganesh",
      "text_key": "biodata.header.ganesh",
      "shloka": "वक्रतुण्ड महाकाय सूर्यकोटि समप्रभ।\nनिर्विघ्नं कुरु मे देव सर्वकार्येषु सर्वदा॥"
    },
    {
      "key": "kuldevta",
      "label_key": "biodata.header_option.kuldevta",
      "text_key": "biodata.header.kuldevta"
    },
    {
      "key": "shri",
      "label_key": "biodata.header_option.shri",
      "text_key": "biodata.header.shri"
    },
    {
      "key": "none",
      "label_key": "biodata.header_option.none"
    }
  ]
}', 'published', now());

INSERT INTO i18n_strings (key, lang, value) VALUES
    ('biodata.section.personal', 'en', 'Personal details'),
    ('biodata.section.personal', 'hi', 'व्यक्तिगत जानकारी'),
    ('biodata.section.personal', 'mr', 'वैयक्तिक माहिती'),
    ('biodata.section.horoscope', 'en', 'Horoscope details'),
    ('biodata.section.horoscope', 'hi', 'कुंडली विवरण'),
    ('biodata.section.horoscope', 'mr', 'पत्रिका माहिती'),
    ('biodata.section.family', 'en', 'Family details'),
    ('biodata.section.family', 'hi', 'पारिवारिक जानकारी'),
    ('biodata.section.family', 'mr', 'कौटुंबिक माहिती'),
    ('biodata.section.contact', 'en', 'Contact'),
    ('biodata.section.contact', 'hi', 'संपर्क'),
    ('biodata.section.contact', 'mr', 'संपर्क'),
    ('biodata.section.about', 'en', 'About me and expectations'),
    ('biodata.section.about', 'hi', 'मेरे बारे में और अपेक्षाएँ'),
    ('biodata.section.about', 'mr', 'माझ्याबद्दल व अपेक्षा'),
    ('biodata.full_name', 'en', 'Full name'),
    ('biodata.full_name', 'hi', 'पूरा नाम'),
    ('biodata.full_name', 'mr', 'संपूर्ण नाव'),
    ('biodata.birth_date', 'en', 'Date of birth'),
    ('biodata.birth_date', 'hi', 'जन्म तिथि'),
    ('biodata.birth_date', 'mr', 'जन्मतारीख'),
    ('biodata.birth_time', 'en', 'Time of birth'),
    ('biodata.birth_time', 'hi', 'जन्म समय'),
    ('biodata.birth_time', 'mr', 'जन्मवेळ'),
    ('biodata.birth_place', 'en', 'Place of birth'),
    ('biodata.birth_place', 'hi', 'जन्म स्थान'),
    ('biodata.birth_place', 'mr', 'जन्मस्थळ'),
    ('biodata.height', 'en', 'Height (cm)'),
    ('biodata.height', 'hi', 'ऊँचाई (सेमी)'),
    ('biodata.height', 'mr', 'उंची (सेंमी)'),
    ('biodata.blood_group', 'en', 'Blood group'),
    ('biodata.blood_group', 'hi', 'रक्त समूह'),
    ('biodata.blood_group', 'mr', 'रक्तगट'),
    ('biodata.education', 'en', 'Education'),
    ('biodata.education', 'hi', 'शिक्षा'),
    ('biodata.education', 'mr', 'शिक्षण'),
    ('biodata.occupation', 'en', 'Occupation'),
    ('biodata.occupation', 'hi', 'व्यवसाय'),
    ('biodata.occupation', 'mr', 'व्यवसाय'),
    ('biodata.income', 'en', 'Annual income'),
    ('biodata.income', 'hi', 'वार्षिक आय'),
    ('biodata.income', 'mr', 'वार्षिक उत्पन्न'),
    ('biodata.rashi', 'en', 'Rashi'),
    ('biodata.rashi', 'hi', 'राशि'),
    ('biodata.rashi', 'mr', 'रास'),
    ('biodata.nakshatra', 'en', 'Nakshatra'),
    ('biodata.nakshatra', 'hi', 'नक्षत्र'),
    ('biodata.nakshatra', 'mr', 'नक्षत्र'),
    ('biodata.gotra', 'en', 'Gotra'),
    ('biodata.gotra', 'hi', 'गोत्र'),
    ('biodata.gotra', 'mr', 'गोत्र'),
    ('biodata.kul_devta', 'en', 'Kul devta'),
    ('biodata.kul_devta', 'hi', 'कुलदेवता'),
    ('biodata.kul_devta', 'mr', 'कुलदैवत'),
    ('biodata.devak', 'en', 'Devak'),
    ('biodata.devak', 'hi', 'देवक'),
    ('biodata.devak', 'mr', 'देवक'),
    ('biodata.nadi', 'en', 'Nadi'),
    ('biodata.nadi', 'hi', 'नाड़ी'),
    ('biodata.nadi', 'mr', 'नाडी'),
    ('biodata.gan', 'en', 'Gan'),
    ('biodata.gan', 'hi', 'गण'),
    ('biodata.gan', 'mr', 'गण'),
    ('biodata.father_name', 'en', 'Father''s name'),
    ('biodata.father_name', 'hi', 'पिता का नाम'),
    ('biodata.father_name', 'mr', 'वडिलांचे नाव'),
    ('biodata.father_occupation', 'en', 'Father''s occupation'),
    ('biodata.father_occupation', 'hi', 'पिता का व्यवसाय'),
    ('biodata.father_occupation', 'mr', 'वडिलांचा व्यवसाय'),
    ('biodata.mother_name', 'en', 'Mother''s name'),
    ('biodata.mother_name', 'hi', 'माता का नाम'),
    ('biodata.mother_name', 'mr', 'आईचे नाव'),
    ('biodata.mama_name', 'en', 'Maternal uncle (Mama)'),
    ('biodata.mama_name', 'hi', 'मामा'),
    ('biodata.mama_name', 'mr', 'मामा'),
    ('biodata.siblings', 'en', 'Brothers and sisters'),
    ('biodata.siblings', 'hi', 'भाई-बहन'),
    ('biodata.siblings', 'mr', 'भाऊ-बहीण'),
    ('biodata.native_place', 'en', 'Native place'),
    ('biodata.native_place', 'hi', 'मूल निवास'),
    ('biodata.native_place', 'mr', 'मूळ गाव'),
    ('biodata.contact_name', 'en', 'Contact person'),
    ('biodata.contact_name', 'hi', 'संपर्क व्यक्ति'),
    ('biodata.contact_name', 'mr', 'संपर्क व्यक्ती'),
    ('biodata.contact_phone', 'en', 'Contact number'),
    ('biodata.contact_phone', 'hi', 'संपर्क नंबर'),
    ('biodata.contact_phone', 'mr', 'संपर्क क्रमांक'),
    ('biodata.address', 'en', 'Address'),
    ('biodata.address', 'hi', 'पता'),
    ('biodata.address', 'mr', 'पत्ता'),
    ('biodata.about_me', 'en', 'About me'),
    ('biodata.about_me', 'hi', 'मेरे बारे में'),
    ('biodata.about_me', 'mr', 'माझ्याबद्दल'),
    ('biodata.expectations', 'en', 'Expectations'),
    ('biodata.expectations', 'hi', 'अपेक्षाएँ'),
    ('biodata.expectations', 'mr', 'अपेक्षा'),
    ('rashi.mesh', 'en', 'Mesh (Aries)'),
    ('rashi.mesh', 'hi', 'मेष'),
    ('rashi.mesh', 'mr', 'मेष'),
    ('rashi.vrishabh', 'en', 'Vrishabh (Taurus)'),
    ('rashi.vrishabh', 'hi', 'वृषभ'),
    ('rashi.vrishabh', 'mr', 'वृषभ'),
    ('rashi.mithun', 'en', 'Mithun (Gemini)'),
    ('rashi.mithun', 'hi', 'मिथुन'),
    ('rashi.mithun', 'mr', 'मिथुन'),
    ('rashi.kark', 'en', 'Kark (Cancer)'),
    ('rashi.kark', 'hi', 'कर्क'),
    ('rashi.kark', 'mr', 'कर्क'),
    ('rashi.simha', 'en', 'Simha (Leo)'),
    ('rashi.simha', 'hi', 'सिंह'),
    ('rashi.simha', 'mr', 'सिंह'),
    ('rashi.kanya', 'en', 'Kanya (Virgo)'),
    ('rashi.kanya', 'hi', 'कन्या'),
    ('rashi.kanya', 'mr', 'कन्या'),
    ('rashi.tula', 'en', 'Tula (Libra)'),
    ('rashi.tula', 'hi', 'तुला'),
    ('rashi.tula', 'mr', 'तूळ'),
    ('rashi.vrishchik', 'en', 'Vrishchik (Scorpio)'),
    ('rashi.vrishchik', 'hi', 'वृश्चिक'),
    ('rashi.vrishchik', 'mr', 'वृश्चिक'),
    ('rashi.dhanu', 'en', 'Dhanu (Sagittarius)'),
    ('rashi.dhanu', 'hi', 'धनु'),
    ('rashi.dhanu', 'mr', 'धनु'),
    ('rashi.makar', 'en', 'Makar (Capricorn)'),
    ('rashi.makar', 'hi', 'मकर'),
    ('rashi.makar', 'mr', 'मकर'),
    ('rashi.kumbh', 'en', 'Kumbh (Aquarius)'),
    ('rashi.kumbh', 'hi', 'कुंभ'),
    ('rashi.kumbh', 'mr', 'कुंभ'),
    ('rashi.meen', 'en', 'Meen (Pisces)'),
    ('rashi.meen', 'hi', 'मीन'),
    ('rashi.meen', 'mr', 'मीन'),
    ('nadi.adi', 'en', 'Adi'),
    ('nadi.adi', 'hi', 'आदि'),
    ('nadi.adi', 'mr', 'आद्य'),
    ('nadi.madhya', 'en', 'Madhya'),
    ('nadi.madhya', 'hi', 'मध्य'),
    ('nadi.madhya', 'mr', 'मध्य'),
    ('nadi.antya', 'en', 'Antya'),
    ('nadi.antya', 'hi', 'अंत्य'),
    ('nadi.antya', 'mr', 'अंत्य'),
    ('gan.dev', 'en', 'Dev'),
    ('gan.dev', 'hi', 'देव'),
    ('gan.dev', 'mr', 'देव'),
    ('gan.manushya', 'en', 'Manushya'),
    ('gan.manushya', 'hi', 'मनुष्य'),
    ('gan.manushya', 'mr', 'मनुष्य'),
    ('gan.rakshas', 'en', 'Rakshas'),
    ('gan.rakshas', 'hi', 'राक्षस'),
    ('gan.rakshas', 'mr', 'राक्षस'),
    ('biodata.fieldset.general', 'en', 'General'),
    ('biodata.fieldset.general', 'hi', 'सामान्य'),
    ('biodata.fieldset.general', 'mr', 'सर्वसाधारण'),
    ('biodata.fieldset.marathi', 'en', 'Marathi tradition'),
    ('biodata.fieldset.marathi', 'hi', 'मराठी परंपरा'),
    ('biodata.fieldset.marathi', 'mr', 'मराठी पद्धत'),
    ('biodata.template.classic_saffron', 'en', 'Classic saffron'),
    ('biodata.template.classic_saffron', 'hi', 'पारंपरिक केसरिया'),
    ('biodata.template.classic_saffron', 'mr', 'पारंपरिक केशरी'),
    ('biodata.template.classic_maroon', 'en', 'Classic maroon'),
    ('biodata.template.classic_maroon', 'hi', 'पारंपरिक मैरून'),
    ('biodata.template.classic_maroon', 'mr', 'पारंपरिक मरून'),
    ('biodata.template.modern_blue', 'en', 'Modern blue'),
    ('biodata.template.modern_blue', 'hi', 'आधुनिक नीला'),
    ('biodata.template.modern_blue', 'mr', 'आधुनिक निळा'),
    ('biodata.template.modern_rose', 'en', 'Modern rose'),
    ('biodata.template.modern_rose', 'hi', 'आधुनिक गुलाबी'),
    ('biodata.template.modern_rose', 'mr', 'आधुनिक गुलाबी'),
    ('biodata.template.minimal_green', 'en', 'Simple green'),
    ('biodata.template.minimal_green', 'hi', 'सादा हरा'),
    ('biodata.template.minimal_green', 'mr', 'साधा हिरवा'),
    ('biodata.template.minimal_gold', 'en', 'Simple gold'),
    ('biodata.template.minimal_gold', 'hi', 'सादा सुनहरा'),
    ('biodata.template.minimal_gold', 'mr', 'साधा सोनेरी'),
    ('biodata.header_option.ganesh', 'en', 'Shri Ganesh'),
    ('biodata.header_option.ganesh', 'hi', 'श्री गणेश'),
    ('biodata.header_option.ganesh', 'mr', 'श्री गणेश'),
    ('biodata.header_option.kuldevta', 'en', 'Kul devta'),
    ('biodata.header_option.kuldevta', 'hi', 'कुलदेवता'),
    ('biodata.header_option.kuldevta', 'mr', 'कुलदैवत'),
    ('biodata.header_option.shri', 'en', 'Shri'),
    ('biodata.header_option.shri', 'hi', 'श्री'),
    ('biodata.header_option.shri', 'mr', 'श्री'),
    ('biodata.header_option.none', 'en', 'None'),
    ('biodata.header_option.none', 'hi', 'कुछ नहीं'),
    ('biodata.header_option.none', 'mr', 'काहीही नाही'),
    ('biodata.header.ganesh', 'en', '॥ श्री गणेशाय नमः ॥'),
    ('biodata.header.ganesh', 'hi', '॥ श्री गणेशाय नमः ॥'),
    ('biodata.header.ganesh', 'mr', '॥ श्री गणेशाय नमः ॥'),
    ('biodata.header.shri', 'en', '॥ श्री ॥'),
    ('biodata.header.shri', 'hi', '॥ श्री ॥'),
    ('biodata.header.shri', 'mr', '॥ श्री ॥'),
    ('biodata.header.kuldevta', 'en', '॥ Shri {name} Prasanna ॥'),
    ('biodata.header.kuldevta', 'hi', '॥ श्री {name} प्रसन्न ॥'),
    ('biodata.header.kuldevta', 'mr', '॥ श्री {name} प्रसन्न ॥'),
    ('biodata.sheet_title', 'en', 'Biodata'),
    ('biodata.sheet_title', 'hi', 'बायोडाटा'),
    ('biodata.sheet_title', 'mr', 'परिचय पत्र'),
    ('biodata.watermark', 'en', 'Made with BappaApp'),
    ('biodata.watermark', 'hi', 'बप्पा ऐप से बनाया'),
    ('biodata.watermark', 'mr', 'बाप्पा ॲपवर बनवले'),
    ('biodata.my_list', 'en', 'My biodatas'),
    ('biodata.my_list', 'hi', 'मेरे बायोडाटा'),
    ('biodata.my_list', 'mr', 'माझे बायोडाटा'),
    ('biodata.new', 'en', 'New biodata'),
    ('biodata.new', 'hi', 'नया बायोडाटा'),
    ('biodata.new', 'mr', 'नवा बायोडाटा'),
    ('biodata.edit', 'en', 'Edit biodata'),
    ('biodata.edit', 'hi', 'बायोडाटा बदलें'),
    ('biodata.edit', 'mr', 'बायोडाटा बदला'),
    ('biodata.empty', 'en', 'You have no biodata yet'),
    ('biodata.empty', 'hi', 'अभी कोई बायोडाटा नहीं'),
    ('biodata.empty', 'mr', 'अजून बायोडाटा नाही'),
    ('biodata.private_note', 'en', 'Only you can see your biodata until you share it.'),
    ('biodata.private_note', 'hi', 'जब तक आप साझा न करें, आपका बायोडाटा सिर्फ़ आपको दिखता है।'),
    ('biodata.private_note', 'mr', 'तुम्ही पाठवेपर्यंत तुमचा बायोडाटा फक्त तुम्हालाच दिसतो.'),
    ('biodata.field_set', 'en', 'Format'),
    ('biodata.field_set', 'hi', 'प्रारूप'),
    ('biodata.field_set', 'mr', 'पद्धत'),
    ('biodata.template', 'en', 'Design'),
    ('biodata.template', 'hi', 'डिज़ाइन'),
    ('biodata.template', 'mr', 'डिझाइन'),
    ('biodata.header', 'en', 'Top line'),
    ('biodata.header', 'hi', 'शीर्ष पंक्ति'),
    ('biodata.header', 'mr', 'शीर्ष ओळ'),
    ('biodata.language', 'en', 'Language'),
    ('biodata.language', 'hi', 'भाषा'),
    ('biodata.language', 'mr', 'भाषा'),
    ('biodata.second_language', 'en', 'Second language (optional)'),
    ('biodata.second_language', 'hi', 'दूसरी भाषा (वैकल्पिक)'),
    ('biodata.second_language', 'mr', 'दुसरी भाषा (ऐच्छिक)'),
    ('biodata.none', 'en', 'None'),
    ('biodata.none', 'hi', 'कोई नहीं'),
    ('biodata.none', 'mr', 'नाही'),
    ('biodata.photo_add', 'en', 'Add photo'),
    ('biodata.photo_add', 'hi', 'फ़ोटो जोड़ें'),
    ('biodata.photo_add', 'mr', 'फोटो जोडा'),
    ('biodata.photo_change', 'en', 'Change photo'),
    ('biodata.photo_change', 'hi', 'फ़ोटो बदलें'),
    ('biodata.photo_change', 'mr', 'फोटो बदला'),
    ('biodata.photo_remove', 'en', 'Remove photo'),
    ('biodata.photo_remove', 'hi', 'फ़ोटो हटाएँ'),
    ('biodata.photo_remove', 'mr', 'फोटो काढा'),
    ('biodata.save', 'en', 'Save'),
    ('biodata.save', 'hi', 'सहेजें'),
    ('biodata.save', 'mr', 'जतन करा'),
    ('biodata.saved', 'en', 'Saved'),
    ('biodata.saved', 'hi', 'सहेजा गया'),
    ('biodata.saved', 'mr', 'जतन झाले'),
    ('biodata.preview', 'en', 'Preview'),
    ('biodata.preview', 'hi', 'पूर्वावलोकन'),
    ('biodata.preview', 'mr', 'पूर्वावलोकन'),
    ('biodata.share_image', 'en', 'Share image'),
    ('biodata.share_image', 'hi', 'चित्र भेजें'),
    ('biodata.share_image', 'mr', 'चित्र पाठवा'),
    ('biodata.share_pdf', 'en', 'Share PDF'),
    ('biodata.share_pdf', 'hi', 'PDF भेजें'),
    ('biodata.share_pdf', 'mr', 'PDF पाठवा'),
    ('biodata.delete', 'en', 'Delete'),
    ('biodata.delete', 'hi', 'हटाएँ'),
    ('biodata.delete', 'mr', 'हटवा'),
    ('biodata.delete_confirm', 'en', 'Delete this biodata?'),
    ('biodata.delete_confirm', 'hi', 'यह बायोडाटा हटाएँ?'),
    ('biodata.delete_confirm', 'mr', 'हा बायोडाटा हटवायचा?'),
    ('biodata.premium', 'en', 'Premium, coming soon'),
    ('biodata.premium', 'hi', 'प्रीमियम, जल्द आ रहा है'),
    ('biodata.premium', 'mr', 'प्रीमियम, लवकरच'),
    ('biodata.fix_fields', 'en', 'Some fields need attention'),
    ('biodata.fix_fields', 'hi', 'कुछ जानकारी जाँचें'),
    ('biodata.fix_fields', 'mr', 'काही माहिती तपासा'),
    ('biodata.limit', 'en', 'You can keep up to 20 biodatas. Delete one to make another.'),
    ('biodata.limit', 'hi', 'आप 20 बायोडाटा तक रख सकते हैं। नया बनाने के लिए एक हटाएँ।'),
    ('biodata.limit', 'mr', 'तुम्ही 20 बायोडाटा ठेवू शकता. नवा बनवण्यासाठी एक हटवा.'),
    ('form.required', 'en', 'Required'),
    ('form.required', 'hi', 'आवश्यक'),
    ('form.required', 'mr', 'आवश्यक'),
    ('form.invalid', 'en', 'Check this value'),
    ('form.invalid', 'hi', 'इसे जाँचें'),
    ('form.invalid', 'mr', 'हे तपासा'),
    ('form.too_long', 'en', 'Too long'),
    ('form.too_long', 'hi', 'बहुत लंबा'),
    ('form.too_long', 'mr', 'खूप मोठे'),
    ('form.choose', 'en', 'Choose'),
    ('form.choose', 'hi', 'चुनें'),
    ('form.choose', 'mr', 'निवडा'),
    ('common.cancel', 'en', 'Cancel'),
    ('common.cancel', 'hi', 'रद्द करें'),
    ('common.cancel', 'mr', 'रद्द करा'),
    ('common.ok', 'en', 'OK'),
    ('common.ok', 'hi', 'ठीक है'),
    ('common.ok', 'mr', 'ठीक आहे'),
    ('auth.title', 'en', 'Log in'),
    ('auth.title', 'hi', 'लॉग इन'),
    ('auth.title', 'mr', 'लॉग इन'),
    ('auth.why', 'en', 'Log in with your mobile number to save your biodata.'),
    ('auth.why', 'hi', 'बायोडाटा सहेजने के लिए मोबाइल नंबर से लॉग इन करें।'),
    ('auth.why', 'mr', 'बायोडाटा जतन करण्यासाठी मोबाईल नंबरने लॉग इन करा.'),
    ('auth.phone', 'en', 'Mobile number'),
    ('auth.phone', 'hi', 'मोबाइल नंबर'),
    ('auth.phone', 'mr', 'मोबाईल नंबर'),
    ('auth.send_code', 'en', 'Send code'),
    ('auth.send_code', 'hi', 'कोड भेजें'),
    ('auth.send_code', 'mr', 'कोड पाठवा'),
    ('auth.code', 'en', 'Code from SMS'),
    ('auth.code', 'hi', 'SMS में आया कोड'),
    ('auth.code', 'mr', 'SMS मधील कोड'),
    ('auth.verify', 'en', 'Log in'),
    ('auth.verify', 'hi', 'लॉग इन करें'),
    ('auth.verify', 'mr', 'लॉग इन करा'),
    ('auth.wrong_code', 'en', 'That code is wrong or has expired'),
    ('auth.wrong_code', 'hi', 'कोड गलत है या उसकी अवधि खत्म हो गई'),
    ('auth.wrong_code', 'mr', 'कोड चुकीचा आहे किंवा त्याची मुदत संपली')
ON CONFLICT (key, lang) DO NOTHING;
