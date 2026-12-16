-- Aartis for the darshan deities, and festival dates through 2027.
--
-- The aartis are the standard Marathi texts, typed in by hand: they go in as
-- drafts so an editor can proof-read them against a printed aarti sangrah and
-- publish them from the admin. Until then the darshan hides their link.
--
-- Festival dates are for India (sunrise tithi, as most panchangs give them),
-- cross-checked on at least two published calendars, e.g. drikpanchang.com,
-- marathicalendar.in, dharmasthan.in, samvat.in, sanatanmarg.org.

WITH item AS (
    INSERT INTO content_items (slug, type, deity, original_lang, status, sort_order)
    VALUES ('lavthavati-vikrala', 'aarti', 'shiv', 'mr', 'draft', 2)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$लवथवती विक्राळा$t$),
    ('hi', 'title', $t$लवथवती विक्राळा$t$),
    ('en', 'title', $t$Lavthavati Vikrala$t$),
    ('mr', 'original', $t$लवथवती विक्राळा ब्रह्मांडी माळा ।
वीषें कंठ काळा त्रिनेत्रीं ज्वाळा ॥
लावण्यसुंदर मस्तकीं बाळा ।
तेथुनियां जल निर्मळ वाहे झुळझुळां ॥ १ ॥

जय देव जय देव जय श्रीशंकरा ।
आरती ओवाळूं तुज कर्पूरगौरा ॥ धृ. ॥

कर्पूरगौरा भोळा नयनीं विशाळा ।
अर्धांगीं पार्वती सुमनांच्या माळा ॥
विभुतीचें उधळण शितिकंठ नीळा ।
ऐसा शंकर शोभे उमावेल्हाळा ॥ जय देव ॥ २ ॥

देवीं दैत्यीं सागरमंथन पैं केलें ।
त्यामाजीं अवचित हळाहळ जें उठिलें ॥
तें त्वां असुरपणें प्राशन केलें ।
नीळकंठ नाम प्रसिद्ध झालें ॥ जय देव ॥ ३ ॥

व्याघ्रांबर फणिवरधर सुंदर मदनारी ।
पंचानन मनमोहन मुनिजनसुखकारी ॥
शतकोटीचें बीज वाचे उच्चारी ।
रघुकुळटिळक रामदासा अंतरीं ॥ जय देव ॥ ४ ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, deity, original_lang, status, sort_order)
    VALUES ('yuge-atthavis', 'aarti', 'vitthal', 'mr', 'draft', 3)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$युगें अठ्ठावीस विटेवरी उभा$t$),
    ('hi', 'title', $t$युगें अठ्ठावीस विटेवरी उभा$t$),
    ('en', 'title', $t$Yuge Atthavis Vitevari Ubha$t$),
    ('mr', 'original', $t$युगें अठ्ठावीस विटेवरी उभा ।
वामांगीं रखुमाई दिसे दिव्य शोभा ॥
पुंडलिकाचे भेटी परब्रह्म आलें गा ।
चरणीं वाहे भीमा उद्धरी जगा ॥ १ ॥

जय देव जय देव जय पांडुरंगा ।
रखुमाईवल्लभा राईच्या वल्लभा पावें जिवलगा ॥ धृ. ॥

तुळसीमाळा गळां कर ठेवुनि कटीं ।
कांसे पीतांबर कस्तुरि लल्लाटीं ॥
देव सुरवर नित्य येती भेटी ।
गरुड हनुमंत पुढें उभे राहती ॥ जय देव ॥ २ ॥

धन्य वेणुनाद अणुक्षेत्रपाळा ।
सुवर्णाचीं कमळें वनमाळा गळां ॥
राई रखुमाबाई राणीया सकळा ।
ओवाळिती राजा विठोबा सांवळा ॥ जय देव ॥ ३ ॥

ओंवाळूं आरत्या कुर्वंड्या येती ।
चंद्रभागेमाजीं सोडुनियां देती ॥
दिंड्या पताका वैष्णव नाचती ।
पंढरीचा महिमा वर्णावा किती ॥ जय देव ॥ ४ ॥

आषाढी कार्तिकी भक्तजन येती ।
चंद्रभागेमध्यें स्नानें जे करिती ॥
दर्शनहेळामात्रें तयां होय मुक्ती ।
केशवासी नामदेव भावें ओंवाळिती ॥ जय देव ॥ ५ ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, deity, original_lang, status, sort_order)
    VALUES ('trigunatmak-traimurti', 'aarti', 'datta', 'mr', 'draft', 4)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$त्रिगुणात्मक त्रैमूर्ती$t$),
    ('hi', 'title', $t$त्रिगुणात्मक त्रैमूर्ती$t$),
    ('en', 'title', $t$Trigunatmak Traimurti$t$),
    ('mr', 'original', $t$त्रिगुणात्मक त्रैमूर्ती दत्त हा जाणा ।
त्रिगुणी अवतार त्रैलोक्यराणा ॥
नेती नेती शब्द न ये अनुमाना ।
सुरवर मुनिजन योगी समाधि न ये ध्याना ॥ १ ॥

जय देव जय देव जय श्रीगुरुदत्ता ।
आरती ओवाळितां हरली भवचिंता ॥ धृ. ॥

सबाह्य अभ्यंतरी तूं एक दत्त ।
अभाग्यासी कैंची कळेल ही मात ॥
पराही परतली तेथें कैंचा हेत ।
जन्ममरणाचा पुरलासे अंत ॥ जय देव ॥ २ ॥

दत्त येऊनियां उभा ठाकला ।
सद्भावें साष्टांगें प्रणिपात केला ॥
प्रसन्न होऊनि आशीर्वाद दिधला ।
जन्ममरणाचा फेरा चुकविला ॥ जय देव ॥ ३ ॥

दत्त दत्त ऐसें लागलें ध्यान ।
हारपलें मन झालें उन्मन ॥
मीतूंपणाची झाली बोळवण ।
एका जनार्दनीं श्रीदत्तध्यान ॥ जय देव ॥ ४ ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, deity, original_lang, status, sort_order)
    VALUES ('durge-durghat-bhari', 'aarti', 'devi', 'mr', 'draft', 5)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$दुर्गे दुर्घट भारी$t$),
    ('hi', 'title', $t$दुर्गे दुर्घट भारी$t$),
    ('en', 'title', $t$Durge Durghat Bhari$t$),
    ('mr', 'original', $t$दुर्गे दुर्घट भारी तुजविण संसारीं ।
अनाथनाथे अंबे करुणा विस्तारीं ॥
वारीं वारीं जन्ममरणांतें वारीं ।
हारीं पडलों आतां संकट निवारीं ॥ १ ॥

जय देवी जय देवी महिषासुरमथिनी ।
सुरवर ईश्वर वरदे तारक संजीवनी ॥ धृ. ॥

त्रिभुवनभुवनीं पाहतां तुज ऐसी नाहीं ।
चारी श्रमले परंतु न बोलवे कांहीं ॥
साही विवाद करितां पडिले प्रवाहीं ।
ते तूं भक्तांलागीं पावसि लवलाहीं ॥ जय देवी ॥ २ ॥

प्रसन्नवदने प्रसन्न होसी निजदासां ।
क्लेशांपासुनि सोडवीं तोडीं भवपाशा ॥
अंबे तुजवांचून कोण पुरवील आशा ।
नरहरि तल्लिन झाला पदपंकजलेशा ॥ जय देवी ॥ ३ ॥$t$)
) AS t (lang, kind, body);

WITH item AS (
    INSERT INTO content_items (slug, type, deity, original_lang, status, sort_order)
    VALUES ('satrane-uddane', 'aarti', 'hanuman', 'mr', 'draft', 6)
    ON CONFLICT (slug) DO NOTHING
    RETURNING id
)
INSERT INTO content_texts (content_id, lang, kind, body, review_status)
SELECT id, t.lang, t.kind, t.body, 'draft' FROM item, (VALUES
    ('mr', 'title', $t$सत्राणें उड्डाणें$t$),
    ('hi', 'title', $t$सत्राणें उड्डाणें$t$),
    ('en', 'title', $t$Satrane Uddane$t$),
    ('mr', 'original', $t$सत्राणें उड्डाणें हुंकार वदनीं ।
करि डळमळ भूमंडळ सिंधुजळ गगनीं ॥
कडाडिलें ब्रह्मांड धाकें त्रिभुवनीं ।
सुरवर नर निशाचर त्यां झाल्या पळणी ॥ १ ॥

जय देव जय देव जय श्रीहनुमंता ।
तुमचेनि प्रसादें न भीं कृतांता ॥ धृ. ॥

दुमदुमलीं पाताळें उठिला प्रतिशब्द ।
थरथरला धरणीधर मानिला खेद ॥
कडाडिले पर्वत उड्डगण उच्छेद ।
रामीं रामदासा शक्तीचा बोध ॥ जय देव ॥ २ ॥$t$)
) AS t (lang, kind, body);

INSERT INTO festival_dates (festival_key, date, region) VALUES
    ('datta_jayanti', '2026-12-23', 'ALL'),
    ('makar_sankranti', '2027-01-15', 'ALL'),
    ('ratha_saptami', '2027-02-13', 'ALL'),
    ('maha_shivratri', '2027-03-06', 'ALL'),
    ('hanuman_jayanti', '2027-04-20', 'ALL'),
    ('angaraki_chaturthi', '2027-06-22', 'ALL'),
    ('ashadhi_ekadashi', '2027-07-14', 'ALL'),
    ('ganesh_chaturthi', '2027-09-04', 'ALL'),
    ('anant_chaturdashi', '2027-09-14', 'ALL'),
    ('navratri', '2027-09-30', 'ALL'),
    ('navratri', '2027-10-01', 'ALL'),
    ('navratri', '2027-10-02', 'ALL'),
    ('navratri', '2027-10-03', 'ALL'),
    ('navratri', '2027-10-04', 'ALL'),
    ('navratri', '2027-10-05', 'ALL'),
    ('navratri', '2027-10-06', 'ALL'),
    ('navratri', '2027-10-07', 'ALL'),
    ('navratri', '2027-10-08', 'ALL'),
    ('dasara', '2027-10-09', 'ALL'),
    ('kartiki_ekadashi', '2027-11-10', 'ALL'),
    ('datta_jayanti', '2027-12-13', 'ALL')
ON CONFLICT DO NOTHING;

-- Each deity links its aarti; the API shows the link once the aarti is published.
INSERT INTO config_documents (key, variant, version, scope, body, status, published_at)
SELECT key, variant, (SELECT max(version) + 1 FROM config_documents WHERE key = 'master.darshan' AND variant = 'default'),
    scope,
    jsonb_set(body, '{deities}', (
        SELECT jsonb_agg(CASE d ->> 'key'
            WHEN 'shiv' THEN d || '{"aarti": "lavthavati-vikrala"}'::jsonb
            WHEN 'vitthal' THEN d || '{"aarti": "yuge-atthavis"}'::jsonb
            WHEN 'datta' THEN d || '{"aarti": "trigunatmak-traimurti"}'::jsonb
            WHEN 'devi' THEN d || '{"aarti": "durge-durghat-bhari"}'::jsonb
            WHEN 'hanuman' THEN d || '{"aarti": "satrane-uddane"}'::jsonb
            ELSE d END ORDER BY n)
        FROM jsonb_array_elements(body -> 'deities') WITH ORDINALITY AS e (d, n)
    )),
    'draft', now()
FROM config_documents WHERE key = 'master.darshan' AND variant = 'default' AND status = 'published';

UPDATE config_documents SET status = 'archived'
WHERE key = 'master.darshan' AND variant = 'default' AND status = 'published';

UPDATE config_documents SET status = 'published'
WHERE key = 'master.darshan' AND variant = 'default' AND status = 'draft'
    AND version = (SELECT max(version) FROM config_documents WHERE key = 'master.darshan' AND variant = 'default');
