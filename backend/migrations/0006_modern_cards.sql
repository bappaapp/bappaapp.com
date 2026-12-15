-- Modern card designs (aurora, poster, photo) first, for Instagram posts and
-- WhatsApp status; month and weekday names for invitation dates.
UPDATE config_documents SET status = 'archived' WHERE key = 'master.cards' AND status = 'published';
INSERT INTO config_documents (key, variant, version, scope, body, status, published_at) VALUES
('master.cards', 'default', 2, '{}', '{
  "designs": [
    {
      "key": "aurora_saffron",
      "layout": "aurora",
      "name_key": "card.design.aurora_saffron",
      "colors": {
        "primary": "#F97316",
        "accent": "#EC4899",
        "background": "#FFF7ED",
        "text": "#1C1917"
      }
    },
    {
      "key": "poster_crimson",
      "layout": "poster",
      "name_key": "card.design.poster_crimson",
      "colors": {
        "primary": "#881337",
        "accent": "#FBBF24",
        "background": "#4C0519",
        "text": "#FFF1F2"
      }
    },
    {
      "key": "photo_glow",
      "layout": "photo",
      "name_key": "card.design.photo_glow",
      "colors": {
        "primary": "#F59E0B",
        "accent": "#FDE68A",
        "background": "#1C1917",
        "text": "#FFFFFF"
      }
    },
    {
      "key": "aurora_lotus",
      "layout": "aurora",
      "name_key": "card.design.aurora_lotus",
      "colors": {
        "primary": "#A855F7",
        "accent": "#F472B6",
        "background": "#FDF4FF",
        "text": "#1E1B2E"
      }
    },
    {
      "key": "poster_midnight",
      "layout": "poster",
      "name_key": "card.design.poster_midnight",
      "colors": {
        "primary": "#1E1B4B",
        "accent": "#F59E0B",
        "background": "#0B0A26",
        "text": "#F8FAFC"
      }
    },
    {
      "key": "aurora_mint",
      "layout": "aurora",
      "name_key": "card.design.aurora_mint",
      "colors": {
        "primary": "#14B8A6",
        "accent": "#F59E0B",
        "background": "#F0FDFA",
        "text": "#042F2E"
      }
    },
    {
      "key": "poster_saffron",
      "layout": "poster",
      "name_key": "card.design.poster_saffron",
      "colors": {
        "primary": "#EA580C",
        "accent": "#FEF3C7",
        "background": "#9A3412",
        "text": "#FFFFFF"
      }
    },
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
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
        "aurora_saffron",
        "poster_crimson",
        "photo_glow",
        "aurora_lotus",
        "poster_midnight",
        "aurora_mint",
        "poster_saffron",
        "marigold",
        "kumkum",
        "night_gold",
        "rangoli_sun"
      ]
    }
  ]
}', 'published', now());

INSERT INTO i18n_strings (key, lang, value) VALUES
    ('card.format.post', 'en', 'Post 4:5'),
    ('card.format.post', 'hi', 'पोस्ट 4:5'),
    ('card.format.post', 'mr', 'पोस्ट 4:5'),
    ('card.format.status', 'en', 'Status 9:16'),
    ('card.format.status', 'hi', 'स्टेटस 9:16'),
    ('card.format.status', 'mr', 'स्टेटस 9:16'),
    ('card.photo_add', 'en', 'Add photo'),
    ('card.photo_add', 'hi', 'फ़ोटो जोड़ें'),
    ('card.photo_add', 'mr', 'फोटो जोडा'),
    ('card.photo_change', 'en', 'Change photo'),
    ('card.photo_change', 'hi', 'फ़ोटो बदलें'),
    ('card.photo_change', 'mr', 'फोटो बदला'),
    ('card.photo_remove', 'en', 'Remove'),
    ('card.photo_remove', 'hi', 'हटाएँ'),
    ('card.photo_remove', 'mr', 'काढा'),
    ('card.photo_hint', 'en', 'This design uses your photo'),
    ('card.photo_hint', 'hi', 'इस डिज़ाइन में आपकी फ़ोटो लगती है'),
    ('card.photo_hint', 'mr', 'या डिझाइनमध्ये तुमचा फोटो लागतो'),
    ('card.design.aurora_saffron', 'en', 'Saffron glow'),
    ('card.design.aurora_saffron', 'hi', 'केसरिया आभा'),
    ('card.design.aurora_saffron', 'mr', 'केशरी आभा'),
    ('card.design.poster_crimson', 'en', 'Crimson poster'),
    ('card.design.poster_crimson', 'hi', 'लाल पोस्टर'),
    ('card.design.poster_crimson', 'mr', 'लाल पोस्टर'),
    ('card.design.photo_glow', 'en', 'Your photo'),
    ('card.design.photo_glow', 'hi', 'आपकी फ़ोटो'),
    ('card.design.photo_glow', 'mr', 'तुमचा फोटो'),
    ('card.design.aurora_lotus', 'en', 'Lotus glow'),
    ('card.design.aurora_lotus', 'hi', 'कमल आभा'),
    ('card.design.aurora_lotus', 'mr', 'कमळ आभा'),
    ('card.design.poster_midnight', 'en', 'Midnight poster'),
    ('card.design.poster_midnight', 'hi', 'मध्यरात्रि पोस्टर'),
    ('card.design.poster_midnight', 'mr', 'मध्यरात्र पोस्टर'),
    ('card.design.aurora_mint', 'en', 'Mint glow'),
    ('card.design.aurora_mint', 'hi', 'पुदीना आभा'),
    ('card.design.aurora_mint', 'mr', 'पुदिना आभा'),
    ('card.design.poster_saffron', 'en', 'Saffron poster'),
    ('card.design.poster_saffron', 'hi', 'केसरिया पोस्टर'),
    ('card.design.poster_saffron', 'mr', 'केशरी पोस्टर'),
    ('month.1', 'en', 'January'),
    ('month.1', 'hi', 'जनवरी'),
    ('month.1', 'mr', 'जानेवारी'),
    ('month.2', 'en', 'February'),
    ('month.2', 'hi', 'फ़रवरी'),
    ('month.2', 'mr', 'फेब्रुवारी'),
    ('month.3', 'en', 'March'),
    ('month.3', 'hi', 'मार्च'),
    ('month.3', 'mr', 'मार्च'),
    ('month.4', 'en', 'April'),
    ('month.4', 'hi', 'अप्रैल'),
    ('month.4', 'mr', 'एप्रिल'),
    ('month.5', 'en', 'May'),
    ('month.5', 'hi', 'मई'),
    ('month.5', 'mr', 'मे'),
    ('month.6', 'en', 'June'),
    ('month.6', 'hi', 'जून'),
    ('month.6', 'mr', 'जून'),
    ('month.7', 'en', 'July'),
    ('month.7', 'hi', 'जुलाई'),
    ('month.7', 'mr', 'जुलै'),
    ('month.8', 'en', 'August'),
    ('month.8', 'hi', 'अगस्त'),
    ('month.8', 'mr', 'ऑगस्ट'),
    ('month.9', 'en', 'September'),
    ('month.9', 'hi', 'सितंबर'),
    ('month.9', 'mr', 'सप्टेंबर'),
    ('month.10', 'en', 'October'),
    ('month.10', 'hi', 'अक्टूबर'),
    ('month.10', 'mr', 'ऑक्टोबर'),
    ('month.11', 'en', 'November'),
    ('month.11', 'hi', 'नवंबर'),
    ('month.11', 'mr', 'नोव्हेंबर'),
    ('month.12', 'en', 'December'),
    ('month.12', 'hi', 'दिसंबर'),
    ('month.12', 'mr', 'डिसेंबर'),
    ('weekday.1', 'en', 'Monday'),
    ('weekday.1', 'hi', 'सोमवार'),
    ('weekday.1', 'mr', 'सोमवार'),
    ('weekday.2', 'en', 'Tuesday'),
    ('weekday.2', 'hi', 'मंगलवार'),
    ('weekday.2', 'mr', 'मंगळवार'),
    ('weekday.3', 'en', 'Wednesday'),
    ('weekday.3', 'hi', 'बुधवार'),
    ('weekday.3', 'mr', 'बुधवार'),
    ('weekday.4', 'en', 'Thursday'),
    ('weekday.4', 'hi', 'गुरुवार'),
    ('weekday.4', 'mr', 'गुरुवार'),
    ('weekday.5', 'en', 'Friday'),
    ('weekday.5', 'hi', 'शुक्रवार'),
    ('weekday.5', 'mr', 'शुक्रवार'),
    ('weekday.6', 'en', 'Saturday'),
    ('weekday.6', 'hi', 'शनिवार'),
    ('weekday.6', 'mr', 'शनिवार'),
    ('weekday.7', 'en', 'Sunday'),
    ('weekday.7', 'hi', 'रविवार'),
    ('weekday.7', 'mr', 'रविवार')
ON CONFLICT (key, lang) DO NOTHING;
