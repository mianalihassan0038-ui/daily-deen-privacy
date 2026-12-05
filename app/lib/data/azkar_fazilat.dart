// Short virtue (فضیلت) lines for the morning and evening azkar, keyed by
// Zikr.id. Each line follows the hadith in the item's reference; where no
// specific reward is narrated, it only states the Sunnah practice.
// Please have these reviewed by a scholar before publishing.

const Map<String, String> azkarFazilat = {
  'four_words':
      'فجر سے طلوعِ آفتاب تک اللہ کا ذکر کرنے والوں کے ساتھ بیٹھنا نبی ﷺ کو چار غلام آزاد کرنے سے زیادہ محبوب تھا۔',
  'kursi': 'صبح پڑھنے والا شام تک اور شام کو پڑھنے والا صبح تک شیاطین و جنات سے محفوظ رہتا ہے۔',
  'three_quls': 'صبح و شام تین تین مرتبہ پڑھنا ہر (برائی) سے کافی ہو جاتا ہے۔',
  'adada_khalqihi': 'یہ کلمات صبح سے پڑھے گئے لمبے اذکار سے وزن میں زیادہ بھاری ہیں۔',
  'la_yadurru': 'صبح و شام تین مرتبہ پڑھنے والے کو کوئی چیز نقصان نہیں پہنچا سکتی۔',
  'bika_m': 'نبی ﷺ اپنے صحابہ کو صبح کے وقت یہ دعا پڑھنا سکھاتے تھے۔',
  'bika_e': 'نبی ﷺ اپنے صحابہ کو شام کے وقت یہ دعا پڑھنا سکھاتے تھے۔',
  'fitrah_m': 'نبی ﷺ صبح کے وقت یہ کلمات پڑھا کرتے تھے۔',
  'fitrah_e': 'نبی ﷺ شام کے وقت یہ کلمات پڑھا کرتے تھے۔',
  'ilman_nafia': 'نبی ﷺ فجر کی نماز کے بعد یہ دعا مانگا کرتے تھے۔',
  'fatir': 'نبی ﷺ نے حضرت ابو بکرؓ کو صبح، شام اور سوتے وقت یہ دعا پڑھنے کا حکم دیا۔',
  'mulk_m': 'نبی ﷺ ہر صبح یہ دعا پڑھا کرتے تھے۔',
  'mulk_e': 'نبی ﷺ ہر شام یہ دعا پڑھا کرتے تھے۔',
  'raditu': 'جو صبح و شام تین مرتبہ پڑھے، اللہ پر حق ہے کہ قیامت کے دن اسے راضی کرے۔',
  'afini_badani': 'نبی ﷺ صبح و شام تین تین مرتبہ یہ دعا پڑھا کرتے تھے۔',
  'ya_hayyu': 'نبی ﷺ نے حضرت فاطمہؓ کو صبح و شام یہ دعا پڑھنے کی وصیت فرمائی۔',
  'sayyid_istighfar':
      'یقین کے ساتھ دن میں پڑھ کر شام سے پہلے فوت ہو جائے یا رات میں پڑھ کر صبح سے پہلے، تو وہ جنتی ہے۔',
  'afw_afiyah': 'نبی ﷺ صبح و شام یہ دعا کبھی نہیں چھوڑتے تھے۔',
  'audhu_kalimat': 'جو شام کو یہ کلمات پڑھے، اس رات اسے کوئی زہریلا جانور نقصان نہیں دے گا۔',
  'tahlil_10': 'دس گردنیں آزاد کرنے کا ثواب، دس نیکیاں، دس گناہ معاف اور شیطان سے حفاظت۔',
  'ajirni_nar': 'سات مرتبہ پڑھ کر اسی دن یا رات فوت ہو جائے تو جہنم سے بچا لیا جاتا ہے۔',
  'ma_bi_nimah_m': 'صبح یہ دعا پڑھنے والے نے اس دن کا شکر ادا کر دیا۔',
  'ma_bi_nimah_e': 'شام یہ دعا پڑھنے والے نے اس رات کا شکر ادا کر دیا۔',
  'subhan_bihamdihi': 'سو مرتبہ پڑھنے سے گناہ معاف ہو جاتے ہیں، چاہے سمندر کی جھاگ کے برابر ہوں۔',
  'ashhaduka_m': 'جو چار مرتبہ پڑھے، اللہ تعالیٰ اسے جہنم سے آزاد فرما دیتا ہے۔',
  'ashhaduka_e': 'جو چار مرتبہ پڑھے، اللہ تعالیٰ اسے جہنم سے آزاد فرما دیتا ہے۔',
  'nimah_satr_m': 'جو صبح تین مرتبہ پڑھے، اللہ پر حق ہے کہ اس پر اپنی نعمت پوری فرمائے۔',
  'nimah_satr_e': 'جو شام تین مرتبہ پڑھے، اللہ پر حق ہے کہ اس پر اپنی نعمت پوری فرمائے۔',
  'mashaallah': 'صبح و شام اللہ کی قدرت اور مشیت کا اقرار؛ ہر کام اللہ کی توفیق سے ہوتا ہے۔',
  'hamd_rabbi': 'توحید کے اقرار اور اللہ کی حمد کے ساتھ دن اور رات کا آغاز۔',
  'kulli_shaytan': 'نبی ﷺ انہی کلمات سے حضرت حسنؓ اور حضرت حسینؓ کو پناہ میں دیا کرتے تھے۔',
  'ghadabihi': 'نبی ﷺ نے گھبراہٹ اور ڈر کے وقت یہ کلمات پڑھنا سکھایا۔',
  'la_yujawizuhunna': 'یہ دعا جبریلؑ نے نبی ﷺ کو شیاطین کے شر سے حفاظت کے لیے سکھائی۔',
  'wajhillah': 'حضرت کعبؓ کے مطابق ان کلمات کی برکت سے وہ جادو اور برائی سے محفوظ رہے۔',
  'shirk_khafi': 'یہ دعا چھوٹے اور بڑے (پوشیدہ) شرک سے بچاؤ ہے۔',
  'hashr_last': 'صبح پڑھنے والے کے لیے شام تک ستر ہزار فرشتے دعا کرتے ہیں، اور اس دن فوت ہو تو شہید۔',
  'alayka_tawakkaltu': 'حضرت ابو الدرداءؓ کے مطابق پڑھنے والے کی جان، گھر اور مال محفوظ رہتے ہیں۔',
  'ikfini': 'اللہ تعالیٰ دنیا اور آخرت کی ہر فکر میں پڑھنے والے کے لیے کافی ہو جاتا ہے۔',
  'ikfini_2': 'اللہ تعالیٰ دنیا اور آخرت کی ہر فکر میں پڑھنے والے کے لیے کافی ہو جاتا ہے۔',
  'hasbiyallah_7': 'جو صبح و شام سات مرتبہ پڑھے، اللہ اس کی دنیا و آخرت کی فکروں کے لیے کافی ہو جاتا ہے۔',
  'ala_nafsi': 'اپنی جان، دین، گھر والوں اور مال کو اللہ کے نام کی حفاظت میں دینا۔',
  'rabbiyallah': 'اللہ پر توکل اور اس کی قدرت کے اقرار کے ساتھ رات کا آغاز۔',
  'lakal_hamd_m': 'صبح اللہ سے کیے گئے عہد کی تجدید، توبہ اور استغفار۔',
  'lakal_hamd_e': 'شام اللہ سے کیے گئے عہد کی تجدید، توبہ اور استغفار۔',
  'kun_li_jaran': 'تمام مخلوق کے شر اور زیادتی سے اللہ کی پناہ اور حفاظت مانگنا۔',
  'rum_17_19': 'صبح پڑھنے والا دن میں رہ جانے والے (اذکار) اور شام پڑھنے والا رات کے رہ جانے والے پا لیتا ہے۔',
  'tawadaa': 'اللہ کی عظمت، عزت اور قدرت کی کامل حمد۔',
  'adada_ma_khalaqa': 'نبی ﷺ نے فرمایا یہ کلمات کنکریوں پر گن کر تسبیح کرنے سے زیادہ آسان اور افضل ہیں۔',
  'subhan_azim': 'اللہ کی عظمت کی تسبیح اور اس کی مدد پر بھروسہ۔',
};

/// Duas of the prophets: the Quranic background of each dua and, where the
/// Quran or a sahih hadith states it, what Allah granted. Nothing is added
/// beyond these sources. [contextUr, rewardUr, contextEn, rewardEn]; an empty
/// reward means only the background is shown.
const Map<String, List<String>> anbiyaInfo = {
  'anbiya_adam': [
    'جنت میں منع کیے گئے درخت کا پھل کھانے کے بعد حضرت آدمؑ اور حضرت حواؑ نے ندامت کے ساتھ یہ دعا مانگی۔',
    'اللہ تعالیٰ نے ان کی توبہ قبول فرمائی (البقرہ 2:37)۔',
    'After eating from the forbidden tree, Adam and Hawwa (AS) said this dua in regret.',
    'Allah accepted their repentance (Al-Baqarah 2:37).',
  ],
  'anbiya_yunus': [
    'حضرت یونسؑ نے مچھلی کے پیٹ میں، اندھیروں کے اندر یہ دعا مانگی۔',
    'اللہ فرماتا ہے: ہم نے اس کی دعا قبول کی، اسے غم سے نجات دی، اور ہم مومنوں کو اسی طرح نجات دیتے ہیں (الانبیاء 21:88)۔ نبی ﷺ نے فرمایا: جو مسلمان کسی بھی معاملے میں اس دعا سے اپنے رب کو پکارے، اللہ اس کی دعا قبول فرماتا ہے (ترمذی 3505)۔',
    'Yunus (AS) made this dua in the darkness, inside the belly of the fish.',
    'Allah says: "So We answered him and saved him from distress, and thus do We save the believers" (Al-Anbiya 21:88). The Prophet ﷺ said no Muslim calls upon his Lord with it about anything except that Allah answers him (Tirmidhi 3505).',
  ],
  'anbiya_musa_rizq': [
    'مصر سے نکل کر مدین پہنچے، دو عورتوں کے جانوروں کو پانی پلایا، پھر سائے میں بیٹھ کر خالی ہاتھ یہ دعا کی۔',
    'اللہ نے انہیں ٹھکانہ، روزگار اور نیک گھرانہ عطا فرمایا (القصص 28:25–27)۔',
    'Having left Egypt with nothing, Musa (AS) watered the flocks of two women in Madyan, then sat in the shade and made this dua.',
    'Allah gave him shelter, work and a righteous family (Al-Qasas 28:25–27).',
  ],
  'anbiya_musa_asani': [
    'جب حضرت موسیٰؑ کو فرعون کے پاس جانے کا حکم ملا تو اس بڑے کام کے لیے یہ دعا مانگی۔',
    'اللہ نے فرمایا: "اے موسیٰ! تمہاری مانگ تمہیں دے دی گئی" (طٰہٰ 20:36)۔',
    'When Musa (AS) was sent to Pharaoh, he asked for this before the great task.',
    'Allah said: "You have been granted your request, O Musa" (Ta-Ha 20:36).',
  ],
  'anbiya_ayyub': [
    'حضرت ایوبؑ نے لمبی بیماری اور سخت آزمائش میں صبر کے ساتھ یہ دعا کی۔',
    'اللہ نے ان کی دعا قبول کی اور ان کی تکلیف دور فرما دی (الانبیاء 21:84)۔',
    'Ayyub (AS) made this dua with patience through long illness and hardship.',
    'Allah answered him and removed his affliction (Al-Anbiya 21:84).',
  ],
  'anbiya_zakariya': [
    'بڑھاپے میں حضرت مریمؑ کے پاس اللہ کی طرف سے رزق دیکھ کر حضرت زکریاؑ نے وہیں یہ دعا مانگی۔',
    'اللہ نے انہیں حضرت یحییٰؑ کی خوشخبری دی (آلِ عمران 3:39)۔',
    "In old age, seeing Allah's provision with Maryam (AS), Zakariya (AS) made this dua right there.",
    'Allah gave him the good news of Yahya (AS) (Al Imran 3:39).',
  ],
  'anbiya_yusuf': [
    'برسوں کی جدائی کے بعد والدین سے ملاقات اور عزت ملنے پر حضرت یوسفؑ نے اللہ کا شکر ادا کرتے ہوئے یہ دعا کی: سب کچھ پا کر بھی ایمان پر خاتمے کی فکر۔',
    '',
    'After years apart, reunited with his parents and honoured, Yusuf (AS) thanked Allah and asked to die as a Muslim.',
    '',
  ],
  'anbiya_ibrahim': [
    'حضرت ابراہیمؑ نے مکہ میں اپنی اولاد کو بسانے کے بعد جو دعائیں کیں، یہ ان میں سے ایک ہے (ابراہیم 14:35–41)۔ اپنے اور اولاد کے لیے نماز کی پابندی مانگی۔',
    '',
    'One of the duas Ibrahim (AS) made after settling his family in Makkah (Ibrahim 14:35–41): steadfast prayer for himself and his children.',
    '',
  ],
  'anbiya_nuh': [
    'حضرت نوحؑ نے اپنی قوم کو بہت لمبے عرصے دعوت دینے کے بعد یہ دعا کی، جس میں والدین اور سب مومنوں کے لیے بخشش مانگی۔',
    '',
    'After calling his people for a very long time, Nuh (AS) asked forgiveness for himself, his parents and all believers.',
    '',
  ],
  'anbiya_sulaiman': [
    'چیونٹی کی بات سن کر حضرت سلیمانؑ مسکرائے اور اللہ کی نعمتوں پر شکر کی توفیق مانگی (النمل 27:18–19)۔',
    '',
    "Hearing the ant speak, Sulaiman (AS) smiled and asked Allah for the ability to be grateful (An-Naml 27:18–19).",
    '',
  ],
};
