-- Greeting and invitation makers: occasions, designs, forms and strings.
-- Cards are drawn and shared on the phone; nothing is stored on the server.
INSERT INTO config_documents (key, variant, version, scope, body, status, published_at) VALUES
('master.cards', 'default', 1, '{}', '{
  "designs": [
    {
      "key": "marigold",
      "layout": "festive",
      "name_key": "card.design.marigold",
      "colors": {
        "primary": "#C2410C",
        "accent": "#F59E0B",
        "background": "#FFF7E8",
        "text": "#2B1A12"
      }
    },
    {
      "key": "kumkum",
      "layout": "festive",
      "name_key": "card.design.kumkum",
      "colors": {
        "primary": "#9F1239",
        "accent": "#D97706",
        "background": "#FFF1F2",
        "text": "#3B0A1A"
      }
    },
    {
      "key": "night_gold",
      "layout": "night",
      "name_key": "card.design.night_gold",
      "colors": {
        "primary": "#3A0D2A",
        "accent": "#FBBF24",
        "background": "#170B12",
        "text": "#FFF7E8"
      }
    },
    {
      "key": "peacock",
      "layout": "night",
      "name_key": "card.design.peacock",
      "colors": {
        "primary": "#0F3D4A",
        "accent": "#2DD4BF",
        "background": "#06202A",
        "text": "#F0FDFA"
      }
    },
    {
      "key": "rangoli_pink",
      "layout": "rangoli",
      "name_key": "card.design.rangoli_pink",
      "colors": {
        "primary": "#BE185D",
        "accent": "#F59E0B",
        "background": "#FFF5FA",
        "text": "#3B0A24"
      }
    },
    {
      "key": "rangoli_sun",
      "layout": "rangoli",
      "name_key": "card.design.rangoli_sun",
      "colors": {
        "primary": "#B45309",
        "accent": "#DC2626",
        "background": "#FFFBEB",
        "text": "#2B1A12"
      }
    }
  ],
  "occasions": [
    {
      "key": "ganesh_chaturthi",
      "kind": "greeting",
      "name_key": "card.occasion.ganesh_chaturthi",
      "title_key": "card.title.ganesh_chaturthi",
      "header_key": "card.header.ganesh_chaturthi",
      "form": "card_greeting",
      "motif": "toran",
      "message_keys": [
        "card.msg.ganesh_chaturthi.1",
        "card.msg.ganesh_chaturthi.2"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "peacock",
        "rangoli_pink",
        "rangoli_sun"
      ]
    },
    {
      "key": "diwali",
      "kind": "greeting",
      "name_key": "card.occasion.diwali",
      "title_key": "card.title.diwali",
      "header_key": "card.header.diwali",
      "form": "card_greeting",
      "motif": "diya",
      "message_keys": [
        "card.msg.diwali.1",
        "card.msg.diwali.2"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "peacock",
        "rangoli_pink",
        "rangoli_sun"
      ]
    },
    {
      "key": "navratri",
      "kind": "greeting",
      "name_key": "card.occasion.navratri",
      "title_key": "card.title.navratri",
      "header_key": "card.header.navratri",
      "form": "card_greeting",
      "motif": "mandala",
      "message_keys": [
        "card.msg.navratri.1",
        "card.msg.navratri.2"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "peacock",
        "rangoli_pink",
        "rangoli_sun"
      ]
    },
    {
      "key": "gudi_padwa",
      "kind": "greeting",
      "name_key": "card.occasion.gudi_padwa",
      "title_key": "card.title.gudi_padwa",
      "header_key": "card.header.gudi_padwa",
      "form": "card_greeting",
      "motif": "toran",
      "message_keys": [
        "card.msg.gudi_padwa.1",
        "card.msg.gudi_padwa.2"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "peacock",
        "rangoli_pink",
        "rangoli_sun"
      ]
    },
    {
      "key": "makar_sankranti",
      "kind": "greeting",
      "name_key": "card.occasion.makar_sankranti",
      "title_key": "card.title.makar_sankranti",
      "header_key": "card.header.makar_sankranti",
      "form": "card_greeting",
      "motif": "mandala",
      "message_keys": [
        "card.msg.makar_sankranti.1",
        "card.msg.makar_sankranti.2"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "peacock",
        "rangoli_pink",
        "rangoli_sun"
      ]
    },
    {
      "key": "good_morning",
      "kind": "greeting",
      "name_key": "card.occasion.good_morning",
      "title_key": "card.title.good_morning",
      "header_key": "card.header.good_morning",
      "form": "card_greeting",
      "motif": "diya",
      "message_keys": [
        "card.msg.good_morning.1",
        "card.msg.good_morning.2"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "peacock",
        "rangoli_pink",
        "rangoli_sun"
      ]
    },
    {
      "key": "ganpati_darshan",
      "kind": "invite",
      "name_key": "card.occasion.ganpati_darshan",
      "title_key": "card.title.ganpati_darshan",
      "header_key": "card.header.ganpati_darshan",
      "form": "card_invite",
      "motif": "toran",
      "message_keys": [
        "card.msg.ganpati_darshan.1"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "rangoli_sun"
      ]
    },
    {
      "key": "satyanarayan_puja",
      "kind": "invite",
      "name_key": "card.occasion.satyanarayan_puja",
      "title_key": "card.title.satyanarayan_puja",
      "header_key": "card.header.satyanarayan_puja",
      "form": "card_invite",
      "motif": "kalash",
      "message_keys": [
        "card.msg.satyanarayan_puja.1"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "rangoli_sun"
      ]
    },
    {
      "key": "griha_pravesh",
      "kind": "invite",
      "name_key": "card.occasion.griha_pravesh",
      "title_key": "card.title.griha_pravesh",
      "header_key": "card.header.griha_pravesh",
      "form": "card_invite",
      "motif": "kalash",
      "message_keys": [
        "card.msg.griha_pravesh.1"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "rangoli_sun"
      ]
    },
    {
      "key": "haldi_kunku",
      "kind": "invite",
      "name_key": "card.occasion.haldi_kunku",
      "title_key": "card.title.haldi_kunku",
      "header_key": "card.header.haldi_kunku",
      "form": "card_invite",
      "motif": "mandala",
      "message_keys": [
        "card.msg.haldi_kunku.1"
      ],
      "designs": [
        "marigold",
        "kumkum",
        "night_gold",
        "rangoli_sun"
      ]
    }
  ]
}', 'published', now()),
('form.card_greeting', 'default', 1, '{}', '{
  "fields": [
    {
      "id": "to_name",
      "type": "text",
      "label_key": "card.to",
      "max_length": 60
    },
    {
      "id": "message",
      "type": "textarea",
      "label_key": "card.message",
      "max_length": 300
    },
    {
      "id": "from_name",
      "type": "text",
      "label_key": "card.from",
      "required": true,
      "max_length": 80
    }
  ]
}', 'published', now()),
('form.card_invite', 'default', 1, '{}', '{
  "fields": [
    {
      "id": "host_names",
      "type": "text",
      "label_key": "card.hosts",
      "required": true,
      "max_length": 120
    },
    {
      "id": "event_date",
      "type": "date",
      "label_key": "card.date",
      "required": true
    },
    {
      "id": "event_time",
      "type": "time",
      "label_key": "card.time"
    },
    {
      "id": "venue",
      "type": "textarea",
      "label_key": "card.venue",
      "required": true,
      "max_length": 200
    },
    {
      "id": "message",
      "type": "textarea",
      "label_key": "card.message",
      "max_length": 300
    },
    {
      "id": "contact_phone",
      "type": "phone",
      "label_key": "card.contact"
    }
  ]
}', 'published', now());

INSERT INTO i18n_strings (key, lang, value) VALUES
    ('create.cards', 'en', 'Greetings and invitations'),
    ('create.cards', 'hi', 'शुभकामनाएँ और निमंत्रण'),
    ('create.cards', 'mr', 'शुभेच्छा आणि निमंत्रणे'),
    ('card.greetings', 'en', 'Greetings'),
    ('card.greetings', 'hi', 'शुभकामनाएँ'),
    ('card.greetings', 'mr', 'शुभेच्छा'),
    ('card.invitations', 'en', 'Invitations'),
    ('card.invitations', 'hi', 'निमंत्रण'),
    ('card.invitations', 'mr', 'निमंत्रणे'),
    ('card.choose_occasion', 'en', 'What is it for?'),
    ('card.choose_occasion', 'hi', 'किस अवसर के लिए?'),
    ('card.choose_occasion', 'mr', 'कोणत्या प्रसंगासाठी?'),
    ('card.design', 'en', 'Design'),
    ('card.design', 'hi', 'डिज़ाइन'),
    ('card.design', 'mr', 'डिझाइन'),
    ('card.details', 'en', 'Details'),
    ('card.details', 'hi', 'विवरण'),
    ('card.details', 'mr', 'तपशील'),
    ('card.message_ideas', 'en', 'Message ideas'),
    ('card.message_ideas', 'hi', 'संदेश सुझाव'),
    ('card.message_ideas', 'mr', 'संदेशाच्या कल्पना'),
    ('card.to', 'en', 'To (optional)'),
    ('card.to', 'hi', 'किसके लिए (वैकल्पिक)'),
    ('card.to', 'mr', 'कोणासाठी (ऐच्छिक)'),
    ('card.from', 'en', 'From'),
    ('card.from', 'hi', 'की ओर से'),
    ('card.from', 'mr', 'यांच्याकडून'),
    ('card.message', 'en', 'Message'),
    ('card.message', 'hi', 'संदेश'),
    ('card.message', 'mr', 'संदेश'),
    ('card.hosts', 'en', 'Hosted by'),
    ('card.hosts', 'hi', 'आयोजक'),
    ('card.hosts', 'mr', 'निमंत्रक'),
    ('card.date', 'en', 'Date'),
    ('card.date', 'hi', 'तारीख'),
    ('card.date', 'mr', 'दिनांक'),
    ('card.time', 'en', 'Time'),
    ('card.time', 'hi', 'समय'),
    ('card.time', 'mr', 'वेळ'),
    ('card.venue', 'en', 'Venue'),
    ('card.venue', 'hi', 'स्थान'),
    ('card.venue', 'mr', 'स्थळ'),
    ('card.contact', 'en', 'Contact number'),
    ('card.contact', 'hi', 'संपर्क नंबर'),
    ('card.contact', 'mr', 'संपर्क क्रमांक'),
    ('card.dear', 'en', 'Dear {name},'),
    ('card.dear', 'hi', 'प्रिय {name},'),
    ('card.dear', 'mr', 'प्रिय {name},'),
    ('card.with_wishes', 'en', 'With best wishes'),
    ('card.with_wishes', 'hi', 'शुभेच्छुक'),
    ('card.with_wishes', 'mr', 'शुभेच्छुक'),
    ('card.invited', 'en', 'You are warmly invited'),
    ('card.invited', 'hi', 'आप सादर आमंत्रित हैं'),
    ('card.invited', 'mr', 'आपणांस सस्नेह निमंत्रण'),
    ('card.share', 'en', 'Share'),
    ('card.share', 'hi', 'शेयर करें'),
    ('card.share', 'mr', 'शेअर करा'),
    ('card.share_pdf', 'en', 'PDF'),
    ('card.share_pdf', 'hi', 'PDF'),
    ('card.share_pdf', 'mr', 'PDF'),
    ('card.fill_required', 'en', 'Fill in the marked fields first'),
    ('card.fill_required', 'hi', 'पहले चिह्नित जानकारी भरें'),
    ('card.fill_required', 'mr', 'आधी खूण केलेली माहिती भरा'),
    ('card.design.marigold', 'en', 'Marigold'),
    ('card.design.marigold', 'hi', 'गेंदा'),
    ('card.design.marigold', 'mr', 'झेंडू'),
    ('card.design.kumkum', 'en', 'Kumkum'),
    ('card.design.kumkum', 'hi', 'कुमकुम'),
    ('card.design.kumkum', 'mr', 'कुंकू'),
    ('card.design.night_gold', 'en', 'Golden night'),
    ('card.design.night_gold', 'hi', 'सुनहरी रात'),
    ('card.design.night_gold', 'mr', 'सोनेरी रात्र'),
    ('card.design.peacock', 'en', 'Peacock'),
    ('card.design.peacock', 'hi', 'मोरपंखी'),
    ('card.design.peacock', 'mr', 'मोरपंखी'),
    ('card.design.rangoli_pink', 'en', 'Pink rangoli'),
    ('card.design.rangoli_pink', 'hi', 'गुलाबी रंगोली'),
    ('card.design.rangoli_pink', 'mr', 'गुलाबी रांगोळी'),
    ('card.design.rangoli_sun', 'en', 'Sunny rangoli'),
    ('card.design.rangoli_sun', 'hi', 'सुनहरी रंगोली'),
    ('card.design.rangoli_sun', 'mr', 'पिवळी रांगोळी'),
    ('card.occasion.ganesh_chaturthi', 'en', 'Ganesh Chaturthi'),
    ('card.occasion.ganesh_chaturthi', 'hi', 'गणेश चतुर्थी'),
    ('card.occasion.ganesh_chaturthi', 'mr', 'गणेश चतुर्थी'),
    ('card.title.ganesh_chaturthi', 'en', 'Happy Ganesh Chaturthi'),
    ('card.title.ganesh_chaturthi', 'hi', 'गणेश चतुर्थी की हार्दिक शुभकामनाएँ'),
    ('card.title.ganesh_chaturthi', 'mr', 'गणेश चतुर्थीच्या हार्दिक शुभेच्छा'),
    ('card.header.ganesh_chaturthi', 'en', '॥ श्री गणेशाय नमः ॥'),
    ('card.header.ganesh_chaturthi', 'hi', '॥ श्री गणेशाय नमः ॥'),
    ('card.header.ganesh_chaturthi', 'mr', '॥ श्री गणेशाय नमः ॥'),
    ('card.msg.ganesh_chaturthi.1', 'en', 'May Bappa remove every obstacle and fill your home with joy.'),
    ('card.msg.ganesh_chaturthi.1', 'hi', 'बप्पा आपके सभी विघ्न दूर करें और घर को खुशियों से भर दें।'),
    ('card.msg.ganesh_chaturthi.1', 'mr', 'बाप्पा तुमची सर्व विघ्ने दूर करो आणि घर आनंदाने भरून जावो.'),
    ('card.msg.ganesh_chaturthi.2', 'en', 'Ganpati Bappa Morya! Wishing you wisdom, peace and prosperity.'),
    ('card.msg.ganesh_chaturthi.2', 'hi', 'गणपति बप्पा मोरया! आपको बुद्धि, शांति और समृद्धि मिले।'),
    ('card.msg.ganesh_chaturthi.2', 'mr', 'गणपती बाप्पा मोरया! तुम्हाला बुद्धी, शांती आणि समृद्धी लाभो.'),
    ('card.occasion.diwali', 'en', 'Diwali'),
    ('card.occasion.diwali', 'hi', 'दीपावली'),
    ('card.occasion.diwali', 'mr', 'दिवाळी'),
    ('card.title.diwali', 'en', 'Happy Diwali'),
    ('card.title.diwali', 'hi', 'दीपावली की हार्दिक शुभकामनाएँ'),
    ('card.title.diwali', 'mr', 'दिवाळीच्या हार्दिक शुभेच्छा'),
    ('card.header.diwali', 'en', '॥ शुभ दीपावली ॥'),
    ('card.header.diwali', 'hi', '॥ शुभ दीपावली ॥'),
    ('card.header.diwali', 'mr', '॥ शुभ दीपावली ॥'),
    ('card.msg.diwali.1', 'en', 'May the light of every diya bring happiness and prosperity to your home.'),
    ('card.msg.diwali.1', 'hi', 'हर दीये की रोशनी आपके घर में सुख और समृद्धि लाए।'),
    ('card.msg.diwali.1', 'mr', 'प्रत्येक पणतीचा प्रकाश तुमच्या घरात सुख आणि समृद्धी घेऊन येवो.'),
    ('card.msg.diwali.2', 'en', 'Wishing you and your family a bright and joyful Diwali.'),
    ('card.msg.diwali.2', 'hi', 'आपको और आपके परिवार को दीपावली की ढेरों शुभकामनाएँ।'),
    ('card.msg.diwali.2', 'mr', 'तुम्हाला आणि तुमच्या कुटुंबाला दिवाळीच्या मनःपूर्वक शुभेच्छा.'),
    ('card.occasion.navratri', 'en', 'Navratri'),
    ('card.occasion.navratri', 'hi', 'नवरात्रि'),
    ('card.occasion.navratri', 'mr', 'नवरात्री'),
    ('card.title.navratri', 'en', 'Happy Navratri'),
    ('card.title.navratri', 'hi', 'नवरात्रि की हार्दिक शुभकामनाएँ'),
    ('card.title.navratri', 'mr', 'नवरात्रीच्या हार्दिक शुभेच्छा'),
    ('card.header.navratri', 'en', '॥ जय माता दी ॥'),
    ('card.header.navratri', 'hi', '॥ जय माता दी ॥'),
    ('card.header.navratri', 'mr', '॥ उदे ग अंबे उदे ॥'),
    ('card.msg.navratri.1', 'en', 'May Maa Durga bless you with strength, courage and happiness.'),
    ('card.msg.navratri.1', 'hi', 'माँ दुर्गा आपको शक्ति, साहस और खुशियाँ दें।'),
    ('card.msg.navratri.1', 'mr', 'आई दुर्गा तुम्हाला शक्ती, धैर्य आणि आनंद देवो.'),
    ('card.msg.navratri.2', 'en', 'Nine nights of devotion, a lifetime of blessings.'),
    ('card.msg.navratri.2', 'hi', 'नौ रातों की भक्ति, जीवन भर का आशीर्वाद।'),
    ('card.msg.navratri.2', 'mr', 'नऊ रात्रींची भक्ती, आयुष्यभराचा आशीर्वाद.'),
    ('card.occasion.gudi_padwa', 'en', 'Gudi Padwa'),
    ('card.occasion.gudi_padwa', 'hi', 'गुड़ी पड़वा'),
    ('card.occasion.gudi_padwa', 'mr', 'गुढीपाडवा'),
    ('card.title.gudi_padwa', 'en', 'Happy Gudi Padwa'),
    ('card.title.gudi_padwa', 'hi', 'गुड़ी पड़वा की हार्दिक शुभकामनाएँ'),
    ('card.title.gudi_padwa', 'mr', 'गुढीपाडव्याच्या हार्दिक शुभेच्छा'),
    ('card.header.gudi_padwa', 'en', '॥ शुभ नववर्ष ॥'),
    ('card.header.gudi_padwa', 'hi', '॥ शुभ नववर्ष ॥'),
    ('card.header.gudi_padwa', 'mr', '॥ नववर्षाभिनंदन ॥'),
    ('card.msg.gudi_padwa.1', 'en', 'May the new year bring new hopes, good health and success.'),
    ('card.msg.gudi_padwa.1', 'hi', 'नया वर्ष नई उम्मीदें, अच्छा स्वास्थ्य और सफलता लाए।'),
    ('card.msg.gudi_padwa.1', 'mr', 'नवीन वर्ष नवी आशा, उत्तम आरोग्य आणि यश घेऊन येवो.'),
    ('card.msg.gudi_padwa.2', 'en', 'Raise the gudi and welcome the new year with joy.'),
    ('card.msg.gudi_padwa.2', 'hi', 'गुड़ी उभारें, नए साल का आनंद से स्वागत करें।'),
    ('card.msg.gudi_padwa.2', 'mr', 'गुढी उभारू, आनंदाने नववर्षाचे स्वागत करू.'),
    ('card.occasion.makar_sankranti', 'en', 'Makar Sankranti'),
    ('card.occasion.makar_sankranti', 'hi', 'मकर संक्रांति'),
    ('card.occasion.makar_sankranti', 'mr', 'मकर संक्रांत'),
    ('card.title.makar_sankranti', 'en', 'Happy Makar Sankranti'),
    ('card.title.makar_sankranti', 'hi', 'मकर संक्रांति की हार्दिक शुभकामनाएँ'),
    ('card.title.makar_sankranti', 'mr', 'मकर संक्रांतीच्या हार्दिक शुभेच्छा'),
    ('card.header.makar_sankranti', 'en', '॥ शुभ संक्रांति ॥'),
    ('card.header.makar_sankranti', 'hi', '॥ शुभ संक्रांति ॥'),
    ('card.header.makar_sankranti', 'mr', '॥ तिळगूळ घ्या, गोड गोड बोला ॥'),
    ('card.msg.makar_sankranti.1', 'en', 'May your life be as sweet as til-gul.'),
    ('card.msg.makar_sankranti.1', 'hi', 'तिल-गुड़ की तरह आपका जीवन मीठा हो।'),
    ('card.msg.makar_sankranti.1', 'mr', 'तिळगुळाप्रमाणे तुमचे आयुष्य गोड होवो.'),
    ('card.msg.makar_sankranti.2', 'en', 'May the sun''s journey north bring warmth and new beginnings.'),
    ('card.msg.makar_sankranti.2', 'hi', 'सूर्य का उत्तरायण आपके जीवन में नई ऊर्जा लाए।'),
    ('card.msg.makar_sankranti.2', 'mr', 'सूर्याचे उत्तरायण तुमच्या आयुष्यात नवी ऊर्जा घेऊन येवो.'),
    ('card.occasion.good_morning', 'en', 'Good morning'),
    ('card.occasion.good_morning', 'hi', 'सुप्रभात'),
    ('card.occasion.good_morning', 'mr', 'शुभ सकाळ'),
    ('card.title.good_morning', 'en', 'Good morning'),
    ('card.title.good_morning', 'hi', 'सुप्रभात'),
    ('card.title.good_morning', 'mr', 'शुभ सकाळ'),
    ('card.header.good_morning', 'en', '॥ श्री ॥'),
    ('card.header.good_morning', 'hi', '॥ श्री ॥'),
    ('card.header.good_morning', 'mr', '॥ श्री ॥'),
    ('card.msg.good_morning.1', 'en', 'May God''s grace be with you all day.'),
    ('card.msg.good_morning.1', 'hi', 'ईश्वर की कृपा पूरे दिन आप पर बनी रहे।'),
    ('card.msg.good_morning.1', 'mr', 'देवाची कृपा दिवसभर तुमच्यावर राहो.'),
    ('card.msg.good_morning.2', 'en', 'A new day, a new blessing. Have a peaceful day.'),
    ('card.msg.good_morning.2', 'hi', 'नया दिन, नया आशीर्वाद। आपका दिन शुभ हो।'),
    ('card.msg.good_morning.2', 'mr', 'नवा दिवस, नवा आशीर्वाद. तुमचा दिवस मंगलमय जावो.'),
    ('card.occasion.ganpati_darshan', 'en', 'Ganpati darshan'),
    ('card.occasion.ganpati_darshan', 'hi', 'गणपति दर्शन'),
    ('card.occasion.ganpati_darshan', 'mr', 'गणपती दर्शन'),
    ('card.title.ganpati_darshan', 'en', 'Ganpati darshan at our home'),
    ('card.title.ganpati_darshan', 'hi', 'हमारे घर गणपति दर्शन'),
    ('card.title.ganpati_darshan', 'mr', 'आमच्या घरी गणपती दर्शन'),
    ('card.header.ganpati_darshan', 'en', '॥ श्री गणेशाय नमः ॥'),
    ('card.header.ganpati_darshan', 'hi', '॥ श्री गणेशाय नमः ॥'),
    ('card.header.ganpati_darshan', 'mr', '॥ श्री गणेशाय नमः ॥'),
    ('card.msg.ganpati_darshan.1', 'en', 'Bappa has come home. Please join us for darshan and aarti.'),
    ('card.msg.ganpati_darshan.1', 'hi', 'बप्पा घर पधारे हैं। दर्शन और आरती के लिए अवश्य पधारें।'),
    ('card.msg.ganpati_darshan.1', 'mr', 'आमच्या घरी बाप्पा आले आहेत. दर्शन आणि आरतीसाठी अवश्य या.'),
    ('card.occasion.satyanarayan_puja', 'en', 'Satyanarayan puja'),
    ('card.occasion.satyanarayan_puja', 'hi', 'सत्यनारायण पूजा'),
    ('card.occasion.satyanarayan_puja', 'mr', 'सत्यनारायण पूजा'),
    ('card.title.satyanarayan_puja', 'en', 'Shri Satyanarayan Mahapuja'),
    ('card.title.satyanarayan_puja', 'hi', 'श्री सत्यनारायण महापूजा'),
    ('card.title.satyanarayan_puja', 'mr', 'श्री सत्यनारायण महापूजा'),
    ('card.header.satyanarayan_puja', 'en', '॥ ॐ नमो नारायणाय ॥'),
    ('card.header.satyanarayan_puja', 'hi', '॥ ॐ नमो नारायणाय ॥'),
    ('card.header.satyanarayan_puja', 'mr', '॥ ॐ नमो नारायणाय ॥'),
    ('card.msg.satyanarayan_puja.1', 'en', 'Please join us for the puja and take tirth-prasad.'),
    ('card.msg.satyanarayan_puja.1', 'hi', 'पूजा में सम्मिलित होकर तीर्थ-प्रसाद ग्रहण करें।'),
    ('card.msg.satyanarayan_puja.1', 'mr', 'पूजेस उपस्थित राहून तीर्थप्रसादाचा लाभ घ्यावा.'),
    ('card.occasion.griha_pravesh', 'en', 'Griha pravesh'),
    ('card.occasion.griha_pravesh', 'hi', 'गृह प्रवेश'),
    ('card.occasion.griha_pravesh', 'mr', 'गृहप्रवेश'),
    ('card.title.griha_pravesh', 'en', 'Griha pravesh'),
    ('card.title.griha_pravesh', 'hi', 'गृह प्रवेश'),
    ('card.title.griha_pravesh', 'mr', 'वास्तुशांती व गृहप्रवेश'),
    ('card.header.griha_pravesh', 'en', '॥ श्री गणेशाय नमः ॥'),
    ('card.header.griha_pravesh', 'hi', '॥ श्री गणेशाय नमः ॥'),
    ('card.header.griha_pravesh', 'mr', '॥ श्री गणेशाय नमः ॥'),
    ('card.msg.griha_pravesh.1', 'en', 'We are moving into our new home. Your presence will make it special.'),
    ('card.msg.griha_pravesh.1', 'hi', 'हम अपने नए घर में प्रवेश कर रहे हैं। आपकी उपस्थिति इसे खास बनाएगी।'),
    ('card.msg.griha_pravesh.1', 'mr', 'आम्ही नव्या वास्तूत प्रवेश करत आहोत. आपली उपस्थिती प्रार्थनीय आहे.'),
    ('card.occasion.haldi_kunku', 'en', 'Haldi-kunku'),
    ('card.occasion.haldi_kunku', 'hi', 'हल्दी-कुमकुम'),
    ('card.occasion.haldi_kunku', 'mr', 'हळदीकुंकू'),
    ('card.title.haldi_kunku', 'en', 'Haldi-kunku'),
    ('card.title.haldi_kunku', 'hi', 'हल्दी-कुमकुम समारोह'),
    ('card.title.haldi_kunku', 'mr', 'हळदीकुंकू समारंभ'),
    ('card.header.haldi_kunku', 'en', '॥ श्री ॥'),
    ('card.header.haldi_kunku', 'hi', '॥ श्री ॥'),
    ('card.header.haldi_kunku', 'mr', '॥ श्री ॥'),
    ('card.msg.haldi_kunku.1', 'en', 'Please come for haldi-kunku and vaan.'),
    ('card.msg.haldi_kunku.1', 'hi', 'हल्दी-कुमकुम के लिए अवश्य पधारें।'),
    ('card.msg.haldi_kunku.1', 'mr', 'हळदीकुंकू व वाण घेण्यासाठी अवश्य यावे.')
ON CONFLICT (key, lang) DO NOTHING;
