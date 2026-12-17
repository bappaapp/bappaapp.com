GODS PICTURE LIBRARY
====================
Modern realistic Indian deities for god stories and motivational stories.
Transparent cut-out PNGs at generation (no matte work), cropped only to the alpha margin.
Every picture passed a 2x edge check on white and dark before it counted.

FOLDERS
  wave1-core-gods/            14  Brahma, Vishnu, Shiva, Ganesha, Kartikeya, Hanuman, Durga, Lakshmi, Saraswati, Parvati, Kali, Ganga, Sita, Radha
  wave2-avatars/              11  Matsya, Kurma, Varaha, Narasimha, Vamana, Parashurama, Rama, Krishna (cowherd and charioteer), Balarama, Kalki
  wave3-devas-maharashtra/    15  Indra, Surya, Chandra, Agni, Varuna, Vayu, Yama, Kubera, Dattatreya, Narada, Vitthal with Rukmini, Khandoba with Mhalsa, Tulja Bhavani, Mahalakshmi of Kolhapur, Swami Samarth (seated)
  wave4-story-cast/           24  Ramayana and Mahabharata cast, plus the sants Tukaram and Dnyaneshwar
  wave5-vahanas/              9  Garuda, Nandi, Mushaka, Mayura, Hamsa, Uluka, Shesha, Kamadhenu, Airavata
  wave6-scenes/               11  16:9 scene plates, opaque (no alpha), 1672x941

EVERY PNG HAS A .json SIDECAR
  description, tags, subject, pose, orientation, facing, transparent,
  visible_bbox, base_anchor, center_anchor, category, wave
  visible_bbox, base_anchor and center_anchor come from the alpha channel, so a
  video agent can place and size a figure without looking at the picture.

MANIFEST.json lists every picture with the same fields plus its folder.

CATEGORIES USED FOR THE VIDEOGEN UPLOAD
  gods/asuras    2
  gods/devas     13
  gods/devi      10
  gods/epic      18
  gods/sages     7
  gods/scenes    11
  gods/shiva     7
  gods/vishnu    16

FILE NAMES ARE DEITY FIRST, e.g. shiva-standing-trishul, krishna-cowherd-flute, scene-kailash.
