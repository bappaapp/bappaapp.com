-- Aarti corrections after checking each text against published Marathi
-- sources (shubhpanchang.com, drikpanchang.com, tring.co.in), 2026-12-16.
-- Words change only where the sources agree, or where only one source
-- carries the aarti. Sukhkarta Dukhharta gets its second and third stanzas.

UPDATE content_texts SET body = $t$लवथवती विक्राळा ब्रह्मांडी माळा ।
वीषें कंठ काळा त्रिनेत्रीं ज्वाळा ॥
लावण्यसुंदर मस्तकीं बाळा ।
तेथुनियां जल निर्मळ वाहे झुळझुळां ॥ १ ॥

जय देव जय देव जय श्रीशंकरा ।
आरती ओवाळूं तुज कर्पूरगौरा ॥ धृ. ॥

कर्पूरगौरा भोळा नयनीं विशाळा ।
अर्धांगीं पार्वती सुमनांच्या माळा ॥
विभुतीचें उधळण शितिकंठ नीळा ।
ऐसा शंकर शोभे उमावेल्हाळा ॥ जय देव ॥ २ ॥

देवीं दैत्य सागरमंथन पैं केलें ।
त्यामाजीं अवचित हळाहळ जें उठिलें ॥
तें त्वां असुरपणें प्राशन केलें ।
नीळकंठ नाम प्रसिद्ध झालें ॥ जय देव ॥ ३ ॥

व्याघ्रांबर फणिवरधर सुंदर मदनारी ।
पंचानन मनमोहन मुनिजनसुखकारी ॥
शतकोटीचें बीज वाचे उच्चारी ।
रघुकुळटिळक रामदासा अंतरीं ॥ जय देव ॥ ४ ॥$t$
WHERE lang = 'mr' AND kind = 'original'
    AND content_id = (SELECT id FROM content_items WHERE slug = 'lavthavati-vikrala');

UPDATE content_texts SET body = $t$युगें अठ्ठावीस विटेवरी उभा ।
वामांगीं रखुमाई दिसे दिव्य शोभा ॥
पुंडलिकाचे भेटी परब्रह्म आलें गा ।
चरणीं वाहे भीमा उद्धरी जगा ॥ १ ॥

जय देव जय देव जय पांडुरंगा ।
रखुमाईवल्लभा राईच्या वल्लभा पावें जिवलगा ॥ धृ. ॥

तुळसीमाळा गळां कर ठेवुनी कटीं ।
कांसे पीतांबर कस्तुरी लल्लाटीं ॥
देव सुरवर नित्य येती भेटी ।
गरुड हनुमंत पुढें उभे राहती ॥ जय देव ॥ २ ॥

धन्य वेणुनाद अणुक्षेत्रपाळा ।
सुवर्णाचीं कमळें वनमाळा गळां ॥
राही रखुमाबाई राणीया सकळा ।
ओवाळिती राजा विठोबा सांवळा ॥ जय देव ॥ ३ ॥

ओंवाळूं आरत्या कुरवंड्या येती ।
चंद्रभागेमाजीं सोडुनियां देती ॥
दिंड्या पताका वैष्णव नाचती ।
पंढरीचा महिमा वर्णावा किती ॥ जय देव ॥ ४ ॥

आषाढी कार्तिकी भक्तजन येती ।
चंद्रभागेमध्यें स्नानें जे करिती ॥
दर्शनहेळामात्रें तयां होय मुक्ती ।
केशवासी नामदेव भावें ओंवाळिती ॥ जय देव ॥ ५ ॥$t$
WHERE lang = 'mr' AND kind = 'original'
    AND content_id = (SELECT id FROM content_items WHERE slug = 'yuge-atthavis');

UPDATE content_texts SET body = $t$त्रिगुणात्मक त्रैमूर्ती दत्त हा जाणा ।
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
हरपलें मन झालें उन्मन ॥
मीतूंपणाची झाली बोळवण ।
एका जनार्दनीं श्रीदत्तध्यान ॥ जय देव ॥ ४ ॥$t$
WHERE lang = 'mr' AND kind = 'original'
    AND content_id = (SELECT id FROM content_items WHERE slug = 'trigunatmak-traimurti');

UPDATE content_texts SET body = $t$दुर्गे दुर्घट भारी तुजविण संसारीं ।
अनाथनाथे अंबे करुणा विस्तारीं ॥
वारीं वारीं जन्ममरणांतें वारीं ।
हारीं पडलों आतां संकट निवारीं ॥ १ ॥

जय देवी जय देवी महिषासुरमथिनी ।
सुरवर ईश्वर वरदे तारक संजीवनी ॥ धृ. ॥

त्रिभुवनभुवनीं पाहतां तुज ऐसी नाहीं ।
चारी श्रमले परंतु न बोलवे कांहीं ॥
साही विवाद करितां पडले प्रवाहीं ।
ते तूं भक्तांलागीं पावसि लवलाहीं ॥ जय देवी ॥ २ ॥

प्रसन्नवदने प्रसन्न होसी निजदासां ।
क्लेशांपासुनि सोडवि तोडीं भवपाशा ॥
अंबे तुजवांचून कोण पुरविल आशा ।
नरहरि तल्लिन झाला पदपंकजलेशा ॥ जय देवी ॥ ३ ॥$t$
WHERE lang = 'mr' AND kind = 'original'
    AND content_id = (SELECT id FROM content_items WHERE slug = 'durge-durghat-bhari');

UPDATE content_texts SET body = $t$सत्राणें उड्डाणें हुंकार वदनीं ।
करि डळमळ भूमंडळ सिंधूजळ गगनीं ॥
कडाडिलें ब्रह्मांड धाकें त्रिभुवनीं ।
सुरवर नर निशाचर त्यां झाल्या पळणी ॥ १ ॥

जय देव जय देव जय जय हनुमंता ।
तुमचेनि प्रसादें न भीं कृतांता ॥ धृ. ॥

दुमदुमलीं पाताळें उठिला प्रतिशब्द ।
थरथरला धरणीधर मानिला खेद ॥
कडाडिले पर्वत उड्डुगण उच्छेद ।
रामीं रामदासा शक्तीचा शोध ॥ जय देव ॥ २ ॥$t$
WHERE lang = 'mr' AND kind = 'original'
    AND content_id = (SELECT id FROM content_items WHERE slug = 'satrane-uddane');

UPDATE content_texts SET body = $t$सुखकर्ता दुःखहर्ता वार्ता विघ्नाची ।
नुरवी पुरवी प्रेम कृपा जयाची ॥
सर्वांगीं सुंदर उटी शेंदुराची ।
कंठीं झळके माळ मुक्ताफळांची ॥ १ ॥

जय देव जय देव जय मंगलमूर्ती ।
दर्शनमात्रें मनकामना पुरती ॥ धृ. ॥

रत्नखचित फरा तुज गौरीकुमरा ।
चंदनाची उटी कुंकुमकेशरा ॥
हिरेजडित मुकुट शोभतो बरा ।
रुणझुणती नूपुरें चरणीं घागरिया ॥ जय देव ॥ २ ॥

लंबोदर पीतांबर फणिवरबंधना ।
सरळ सोंड वक्रतुंड त्रिनयना ॥
दास रामाचा वाट पाहे सदना ।
संकटीं पावावें निर्वाणीं रक्षावें सुरवरवंदना ॥ जय देव ॥ ३ ॥$t$
WHERE lang = 'mr' AND kind = 'original'
    AND content_id = (SELECT id FROM content_items WHERE slug = 'sukhkarta-dukhharta');

UPDATE content_texts SET body = $t$Sukhakartā dukhahartā vārtā vighnāchī
Nuravī puravī prem kṛpā jayāchī
Sarvāṅgī sundar uṭī shendurāchī
Kaṇṭhī jhaḷake māḷ muktāphaḷāñchī

Jay dev jay dev jay maṅgalamūrtī
Darshanamātre manakāmanā puratī

Ratnakhachit pharā tuj Gaurīkumarā
Chandanāchī uṭī kuṅkumakesharā
Hirejaḍit mukuṭ shobhato barā
Ruṇajhuṇatī nūpure charaṇī ghāgariyā

Lambodar pītāmbar phaṇivarbandhanā
Saraḷ soṇḍ vakratuṇḍ trinayanā
Dās Rāmāchā vāṭ pāhe sadanā
Saṅkaṭī pāvāve nirvāṇī rakṣāve suravaravandanā$t$
WHERE lang = 'en' AND kind = 'transliteration'
    AND content_id = (SELECT id FROM content_items WHERE slug = 'sukhkarta-dukhharta');

UPDATE content_texts SET body = $t$He brings joy and removes sorrow, and takes away every obstacle. His grace gives love in plenty. His whole body glows with vermilion paste, and a necklace of pearls shines at his neck.

Victory to you, O auspicious one: just seeing you fulfils the wishes of the heart.

O son of Gauri, you wear jewel-studded ornaments, with sandal paste, kumkum and saffron. A diamond-set crown sits finely on your head, and the bells of your anklets chime at your feet.

Big-bellied, dressed in yellow silk, with a serpent for a belt; with your curved trunk and three eyes. Ramdas waits for you at home: come to us in trouble and protect us at the end, O you whom the gods worship.$t$
WHERE lang = 'en' AND kind = 'meaning'
    AND content_id = (SELECT id FROM content_items WHERE slug = 'sukhkarta-dukhharta');

UPDATE content_items SET updated_at = now() WHERE type = 'aarti';
