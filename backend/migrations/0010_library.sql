-- The reading tab becomes a library: shelves (aartis, stotras, mantras,
-- home remedies) with categories inside, all from "master.library".
-- Content items get a category within their shelf; aartis take their deity.
-- The sample stotras, mantras and remedies go in as drafts for an editor to
-- check and publish, like the aartis in 0009.

ALTER TABLE content_items ADD COLUMN category text NOT NULL DEFAULT '';
UPDATE content_items SET category = deity WHERE type IN ('aarti', 'stotra', 'mantra');
CREATE INDEX content_items_shelf ON content_items (status, type, category);

INSERT INTO config_documents (key, variant, version, scope, body, status, published_at) VALUES
('master.library', 'default', 1, '{}', $t${
  "shelves": [
    {
      "key": "aarti",
      "type": "aarti",
      "name_key": "library.aarti",
      "desc_key": "library.aarti.desc",
      "icon": "flame",
      "gradient": "sunrise",
      "layout": "verse",
      "categories": [
        {
          "key": "ganesh",
          "name_key": "deity.ganesh"
        },
        {
          "key": "shiv",
          "name_key": "deity.shiv"
        },
        {
          "key": "vitthal",
          "name_key": "deity.vitthal"
        },
        {
          "key": "datta",
          "name_key": "deity.datta"
        },
        {
          "key": "devi",
          "name_key": "deity.devi"
        },
        {
          "key": "hanuman",
          "name_key": "deity.hanuman"
        },
        {
          "key": "surya",
          "name_key": "deity.surya"
        }
      ]
    },
    {
      "key": "stotra",
      "type": "stotra",
      "name_key": "library.stotra",
      "desc_key": "library.stotra.desc",
      "icon": "book",
      "gradient": "kumkum",
      "layout": "verse",
      "categories": [
        {
          "key": "ganesh",
          "name_key": "deity.ganesh"
        },
        {
          "key": "shiv",
          "name_key": "deity.shiv"
        },
        {
          "key": "vitthal",
          "name_key": "deity.vitthal"
        },
        {
          "key": "datta",
          "name_key": "deity.datta"
        },
        {
          "key": "devi",
          "name_key": "deity.devi"
        },
        {
          "key": "hanuman",
          "name_key": "deity.hanuman"
        },
        {
          "key": "surya",
          "name_key": "deity.surya"
        }
      ]
    },
    {
      "key": "mantra",
      "type": "mantra",
      "name_key": "library.mantra",
      "desc_key": "library.mantra.desc",
      "glyph": "ॐ",
      "gradient": "gold",
      "layout": "verse",
      "categories": [
        {
          "key": "ganesh",
          "name_key": "deity.ganesh"
        },
        {
          "key": "shiv",
          "name_key": "deity.shiv"
        },
        {
          "key": "vitthal",
          "name_key": "deity.vitthal"
        },
        {
          "key": "datta",
          "name_key": "deity.datta"
        },
        {
          "key": "devi",
          "name_key": "deity.devi"
        },
        {
          "key": "hanuman",
          "name_key": "deity.hanuman"
        },
        {
          "key": "surya",
          "name_key": "deity.surya"
        }
      ]
    },
    {
      "key": "remedy",
      "type": "remedy",
      "name_key": "library.remedy",
      "desc_key": "library.remedy.desc",
      "icon": "leaf",
      "gradient": "teal",
      "layout": "prose",
      "note_key": "library.remedy.note",
      "categories": [
        {
          "key": "cold_cough",
          "name_key": "remedy.cat.cold_cough"
        },
        {
          "key": "digestion",
          "name_key": "remedy.cat.digestion"
        },
        {
          "key": "skin_hair",
          "name_key": "remedy.cat.skin_hair"
        },
        {
          "key": "sleep",
          "name_key": "remedy.cat.sleep"
        }
      ]
    }
  ]
}$t$, 'published', now());

INSERT INTO i18n_strings (key, lang, value) VALUES
    ($t$nav.library$t$, 'en', $t$Library$t$),
    ($t$nav.library$t$, 'hi', $t$संग्रह$t$),
    ($t$nav.library$t$, 'mr', $t$संग्रह$t$),
    ($t$library.title$t$, 'en', $t$Library$t$),
    ($t$library.title$t$, 'hi', $t$धार्मिक संग्रह$t$),
    ($t$library.title$t$, 'mr', $t$वाचन संग्रह$t$),
    ($t$library.subtitle$t$, 'en', $t$Aartis, stotras, mantras and more$t$),
    ($t$library.subtitle$t$, 'hi', $t$आरती, स्तोत्र, मंत्र और बहुत कुछ$t$),
    ($t$library.subtitle$t$, 'mr', $t$आरत्या, स्तोत्रे, मंत्र आणि बरेच काही$t$),
    ($t$library.aarti$t$, 'en', $t$Aartis$t$),
    ($t$library.aarti$t$, 'hi', $t$आरती$t$),
    ($t$library.aarti$t$, 'mr', $t$आरत्या$t$),
    ($t$library.aarti.desc$t$, 'en', $t$Sing along at puja time$t$),
    ($t$library.aarti.desc$t$, 'hi', $t$पूजा के समय गाने के लिए$t$),
    ($t$library.aarti.desc$t$, 'mr', $t$पूजेच्या वेळी म्हणण्यासाठी$t$),
    ($t$library.stotra$t$, 'en', $t$Stotras$t$),
    ($t$library.stotra$t$, 'hi', $t$स्तोत्र$t$),
    ($t$library.stotra$t$, 'mr', $t$स्तोत्रे$t$),
    ($t$library.stotra.desc$t$, 'en', $t$Hymns of praise$t$),
    ($t$library.stotra.desc$t$, 'hi', $t$देवताओं की स्तुति$t$),
    ($t$library.stotra.desc$t$, 'mr', $t$देवांची स्तुती$t$),
    ($t$library.mantra$t$, 'en', $t$Mantras$t$),
    ($t$library.mantra$t$, 'hi', $t$मंत्र$t$),
    ($t$library.mantra$t$, 'mr', $t$मंत्र$t$),
    ($t$library.mantra.desc$t$, 'en', $t$For daily jap and meditation$t$),
    ($t$library.mantra.desc$t$, 'hi', $t$रोज़ जप और ध्यान के लिए$t$),
    ($t$library.mantra.desc$t$, 'mr', $t$रोजच्या जप आणि ध्यानासाठी$t$),
    ($t$library.remedy$t$, 'en', $t$Home remedies$t$),
    ($t$library.remedy$t$, 'hi', $t$घरेलू नुस्खे$t$),
    ($t$library.remedy$t$, 'mr', $t$घरगुती उपाय$t$),
    ($t$library.remedy.desc$t$, 'en', $t$Simple remedies from the kitchen$t$),
    ($t$library.remedy.desc$t$, 'hi', $t$रसोई के आसान नुस्खे$t$),
    ($t$library.remedy.desc$t$, 'mr', $t$स्वयंपाकघरातील सोपे उपाय$t$),
    ($t$library.remedy.note$t$, 'en', $t$These home remedies are general information. If the trouble gets worse or does not ease, see a doctor.$t$),
    ($t$library.remedy.note$t$, 'hi', $t$ये घरेलू नुस्खे सामान्य जानकारी के लिए हैं। तकलीफ़ बढ़े या कम न हो तो डॉक्टर से सलाह लें।$t$),
    ($t$library.remedy.note$t$, 'mr', $t$हे घरगुती उपाय सर्वसाधारण माहितीसाठी आहेत. त्रास वाढल्यास किंवा कमी न झाल्यास डॉक्टरांचा सल्ला घ्या.$t$),
    ($t$library.count.one$t$, 'en', $t${count} to read$t$),
    ($t$library.count.one$t$, 'hi', $t${count} पढ़ने को$t$),
    ($t$library.count.one$t$, 'mr', $t${count} वाचण्यासाठी$t$),
    ($t$library.count.other$t$, 'en', $t${count} to read$t$),
    ($t$library.count.other$t$, 'hi', $t${count} पढ़ने को$t$),
    ($t$library.count.other$t$, 'mr', $t${count} वाचण्यासाठी$t$),
    ($t$library.soon$t$, 'en', $t$Coming soon$t$),
    ($t$library.soon$t$, 'hi', $t$जल्द आ रहा है$t$),
    ($t$library.soon$t$, 'mr', $t$लवकरच$t$),
    ($t$library.all$t$, 'en', $t$All$t$),
    ($t$library.all$t$, 'hi', $t$सभी$t$),
    ($t$library.all$t$, 'mr', $t$सर्व$t$),
    ($t$library.empty$t$, 'en', $t$Nothing here yet.$t$),
    ($t$library.empty$t$, 'hi', $t$यहाँ अभी कुछ नहीं है।$t$),
    ($t$library.empty$t$, 'mr', $t$इथे अजून काही नाही.$t$),
    ($t$remedy.cat.cold_cough$t$, 'en', $t$Cold and cough$t$),
    ($t$remedy.cat.cold_cough$t$, 'hi', $t$सर्दी-खांसी$t$),
    ($t$remedy.cat.cold_cough$t$, 'mr', $t$सर्दी-खोकला$t$),
    ($t$remedy.cat.digestion$t$, 'en', $t$Digestion$t$),
    ($t$remedy.cat.digestion$t$, 'hi', $t$पाचन$t$),
    ($t$remedy.cat.digestion$t$, 'mr', $t$पचन$t$),
    ($t$remedy.cat.skin_hair$t$, 'en', $t$Skin and hair$t$),
    ($t$remedy.cat.skin_hair$t$, 'hi', $t$त्वचा और बाल$t$),
    ($t$remedy.cat.skin_hair$t$, 'mr', $t$त्वचा व केस$t$),
    ($t$remedy.cat.sleep$t$, 'en', $t$Sleep and calm$t$),
    ($t$remedy.cat.sleep$t$, 'hi', $t$नींद और शांति$t$),
    ($t$remedy.cat.sleep$t$, 'mr', $t$झोप व शांतता$t$)
ON CONFLICT DO NOTHING;

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('vakratunda-mahakaya', 'mantra', 'ganesh', 'ganesh', 'mr', 'draft', 1)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$वक्रतुण्ड महाकाय$t$),
    ('hi', 'title', $t$वक्रतुण्ड महाकाय$t$),
    ('en', 'title', $t$Vakratunda Mahakaya$t$),
    ('mr', 'original', $t$वक्रतुण्ड महाकाय सूर्यकोटि समप्रभ ।
निर्विघ्नं कुरु मे देव सर्वकार्येषु सर्वदा ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('mahamrityunjaya', 'mantra', 'shiv', 'shiv', 'mr', 'draft', 2)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$महामृत्युंजय मंत्र$t$),
    ('hi', 'title', $t$महामृत्युंजय मंत्र$t$),
    ('en', 'title', $t$Mahamrityunjaya Mantra$t$),
    ('mr', 'original', $t$ॐ त्र्यम्बकं यजामहे सुगन्धिं पुष्टिवर्धनम् ।
उर्वारुकमिव बन्धनान्मृत्योर्मुक्षीय माऽमृतात् ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('gayatri-mantra', 'mantra', 'surya', 'surya', 'mr', 'draft', 3)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$गायत्री मंत्र$t$),
    ('hi', 'title', $t$गायत्री मंत्र$t$),
    ('en', 'title', $t$Gayatri Mantra$t$),
    ('mr', 'original', $t$ॐ भूर्भुवः स्वः ।
तत्सवितुर्वरेण्यं भर्गो देवस्य धीमहि ।
धियो यो नः प्रचोदयात् ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('sarvamangal-mangalye', 'mantra', 'devi', 'devi', 'mr', 'draft', 4)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$सर्वमंगलमांगल्ये$t$),
    ('hi', 'title', $t$सर्वमंगलमांगल्ये$t$),
    ('en', 'title', $t$Sarvamangala Mangalye$t$),
    ('mr', 'original', $t$सर्वमङ्गलमाङ्गल्ये शिवे सर्वार्थसाधिके ।
शरण्ये त्र्यम्बके गौरि नारायणि नमोऽस्तु ते ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('manojavam-marutatulyavegam', 'mantra', 'hanuman', 'hanuman', 'mr', 'draft', 5)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$मनोजवं मारुततुल्यवेगं$t$),
    ('hi', 'title', $t$मनोजवं मारुततुल्यवेगं$t$),
    ('en', 'title', $t$Manojavam Marutatulyavegam$t$),
    ('mr', 'original', $t$मनोजवं मारुततुल्यवेगं जितेन्द्रियं बुद्धिमतां वरिष्ठम् ।
वातात्मजं वानरयूथमुख्यं श्रीरामदूतं शरणं प्रपद्ये ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('sankatnashan-ganesh-stotra', 'stotra', 'ganesh', 'ganesh', 'mr', 'draft', 1)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$संकटनाशन गणेश स्तोत्र$t$),
    ('hi', 'title', $t$संकटनाशन गणेश स्तोत्र$t$),
    ('en', 'title', $t$Sankatnashan Ganesh Stotra$t$),
    ('mr', 'original', $t$प्रणम्य शिरसा देवं गौरीपुत्रं विनायकम् ।
भक्तावासं स्मरेन्नित्यं आयुःकामार्थसिद्धये ॥ १ ॥

प्रथमं वक्रतुण्डं च एकदन्तं द्वितीयकम् ।
तृतीयं कृष्णपिङ्गाक्षं गजवक्त्रं चतुर्थकम् ॥ २ ॥

लम्बोदरं पञ्चमं च षष्ठं विकटमेव च ।
सप्तमं विघ्नराजेन्द्रं धूम्रवर्णं तथाष्टमम् ॥ ३ ॥

नवमं भालचन्द्रं च दशमं तु विनायकम् ।
एकादशं गणपतिं द्वादशं तु गजाननम् ॥ ४ ॥

द्वादशैतानि नामानि त्रिसन्ध्यं यः पठेन्नरः ।
न च विघ्नभयं तस्य सर्वसिद्धिकरं परम् ॥ ५ ॥

विद्यार्थी लभते विद्यां धनार्थी लभते धनम् ।
पुत्रार्थी लभते पुत्रान्मोक्षार्थी लभते गतिम् ॥ ६ ॥

जपेद्गणपतिस्तोत्रं षड्भिर्मासैः फलं लभेत् ।
संवत्सरेण सिद्धिं च लभते नात्र संशयः ॥ ७ ॥

अष्टभ्यो ब्राह्मणेभ्यश्च लिखित्वा यः समर्पयेत् ।
तस्य विद्या भवेत्सर्वा गणेशस्य प्रसादतः ॥ ८ ॥

॥ इति श्रीनारदपुराणे संकटनाशनं नाम श्रीगणपतिस्तोत्रं सम्पूर्णम् ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('shiv-panchakshar-stotra', 'stotra', 'shiv', 'shiv', 'mr', 'draft', 2)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$शिवपंचाक्षर स्तोत्र$t$),
    ('hi', 'title', $t$शिवपंचाक्षर स्तोत्र$t$),
    ('en', 'title', $t$Shiv Panchakshar Stotra$t$),
    ('mr', 'original', $t$नागेन्द्रहाराय त्रिलोचनाय भस्माङ्गरागाय महेश्वराय ।
नित्याय शुद्धाय दिगम्बराय तस्मै नकाराय नमः शिवाय ॥ १ ॥

मन्दाकिनीसलिलचन्दनचर्चिताय नन्दीश्वरप्रमथनाथमहेश्वराय ।
मन्दारपुष्पबहुपुष्पसुपूजिताय तस्मै मकाराय नमः शिवाय ॥ २ ॥

शिवाय गौरीवदनाब्जवृन्दसूर्याय दक्षाध्वरनाशकाय ।
श्रीनीलकण्ठाय वृषध्वजाय तस्मै शिकाराय नमः शिवाय ॥ ३ ॥

वसिष्ठकुम्भोद्भवगौतमार्यमुनीन्द्रदेवार्चितशेखराय ।
चन्द्रार्कवैश्वानरलोचनाय तस्मै वकाराय नमः शिवाय ॥ ४ ॥

यक्षस्वरूपाय जटाधराय पिनाकहस्ताय सनातनाय ।
दिव्याय देवाय दिगम्बराय तस्मै यकाराय नमः शिवाय ॥ ५ ॥

पञ्चाक्षरमिदं पुण्यं यः पठेच्छिवसन्निधौ ।
शिवलोकमवाप्नोति शिवेन सह मोदते ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('haldi-doodh', 'remedy', 'cold_cough', '', 'mr', 'draft', 1)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$हळदीचे दूध$t$),
    ('hi', 'title', $t$हळदीचे दूध$t$),
    ('en', 'title', $t$Turmeric milk$t$),
    ('mr', 'original', $t$एक कप कोमट दुधात पाव चमचा हळद मिसळा.

रात्री झोपण्यापूर्वी हळूहळू प्या. सर्दी-खोकल्यात घशाला आराम मिळतो आणि झोप चांगली लागते.$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('ale-madh', 'remedy', 'cold_cough', '', 'mr', 'draft', 2)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$आले आणि मध$t$),
    ('hi', 'title', $t$आले आणि मध$t$),
    ('en', 'title', $t$Ginger and honey$t$),
    ('mr', 'original', $t$अर्धा चमचा आल्याचा रस एक चमचा मधात मिसळा.

दिवसातून दोनदा चाटण म्हणून घ्या. खोकला आणि घसा खवखवणे यात आराम मिळतो.

एक वर्षाखालील बाळांना मध देऊ नये.$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('ova-pachan', 'remedy', 'digestion', '', 'mr', 'draft', 1)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$ओवा$t$),
    ('hi', 'title', $t$ओवा$t$),
    ('en', 'title', $t$Ajwain for bloating$t$),
    ('mr', 'original', $t$जेवणानंतर पोट जड वाटल्यास किंवा फुगल्यास अर्धा चमचा ओवा चिमूटभर मिठासोबत चावून खा.

किंवा एक चमचा ओवा एक कप पाण्यात उकळून, कोमट झाल्यावर प्या.$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('jire-pani', 'remedy', 'digestion', '', 'mr', 'draft', 2)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$जिऱ्याचे पाणी$t$),
    ('hi', 'title', $t$जिऱ्याचे पाणी$t$),
    ('en', 'title', $t$Cumin water$t$),
    ('mr', 'original', $t$एक चमचा जिरे दोन कप पाण्यात उकळून पाणी अर्धे होऊ द्या.

गाळून कोमट असताना प्या. अपचन आणि गॅसमध्ये उपयोगी.$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('khobrel-tel', 'remedy', 'skin_hair', '', 'mr', 'draft', 1)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$खोबरेल तेलाचा मसाज$t$),
    ('hi', 'title', $t$खोबरेल तेलाचा मसाज$t$),
    ('en', 'title', $t$Coconut oil massage$t$),
    ('mr', 'original', $t$कोरड्या त्वचेसाठी आंघोळीपूर्वी कोमट खोबरेल तेलाने हलका मसाज करा.

केसांसाठी आठवड्यातून दोनदा रात्री मुळांना तेल लावून सकाळी धुवा.$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, category, deity, original_lang, status, sort_order)
    VALUES ('padabhyang', 'remedy', 'sleep', '', 'mr', 'draft', 1)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$पादाभ्यंग$t$),
    ('hi', 'title', $t$पादाभ्यंग$t$),
    ('en', 'title', $t$Foot massage before sleep$t$),
    ('mr', 'original', $t$झोपण्यापूर्वी तळपायांना कोमट तिळाच्या तेलाने किंवा तुपाने पाच मिनिटे मसाज करा.

मन शांत होते आणि झोप लवकर लागते.$t$)
) AS t (lang, kind, body);
