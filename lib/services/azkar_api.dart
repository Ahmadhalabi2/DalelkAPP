
import '../models/models.dart';

class AzkarApi {
  // Get all azkar categories
  static Future<Map<String, List<Zikr>>> getAzkar() async {
    return {
      'morning': _morningAzkar,
      'evening': _eveningAzkar,
      'sleep': _sleepAzkar,
      'tasbih': _tasbihAzkar,
      'afterPrayer': _afterPrayerAzkar,
      'general': _generalAzkar,
    };
  }

  // Get tasbih list for masbaha
  static Future<List<Zikr>> getTasbih() async {
    return _tasbihAzkar;
  }

  // Morning Azkar
  static final List<Zikr> _morningAzkar = [
    Zikr(text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", count: 1, category: "morning", reference: "متفق عليه", benefit: "من قالها كفاه الله ما أهمه من أمر الدنيا والآخرة"),
    Zikr(text: "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ", count: 1, category: "morning", reference: "الترمذي", benefit: "يدفع عنك البلاء"),
    Zikr(text: "اللَّهُمَّ أَعِزَّ الْإِسْلَامَ وَأَذْهِبْ شِرْكَهُ", count: 1, category: "morning", reference: "أحمد", benefit: "تعزيز الإسلام وإزالة الشرك"),
    Zikr(text: "اللَّهُمَّ أَعِذْنِي مِنْ عَذَابِ الْقَبْرِ", count: 1, category: "morning", reference: "الترمذي", benefit: "الاستعاذة من عذاب القبر"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ عَذَابِ جَهَنَّمَ", count: 1, category: "morning", reference: "الترمذي", benefit: "الاستعاذة من عذاب جهنم"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ فِتَنِ الدُّنْيَا", count: 1, category: "morning", reference: "الترمذي", benefit: "الاستعاذة من فتن الدنيا"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ وَفِتَنِ الْمَمَاتِ", count: 1, category: "morning", reference: "أحمد", benefit: "الاستعاذة من عذاب القبر وفتن الممات"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ الْفِتَنِ مَا ظَهَرَ مِنْهَا وَمَا بَطَنَ", count: 1, category: "morning", reference: "البخاري", benefit: "الاستعاذة من كل الفتن"),
    Zikr(text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", count: 3, category: "morning", reference: "أبو داود", benefit: "يدفع كل ضر"),
    Zikr(text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ نَبِيًّا", count: 3, category: "morning", reference: "الترمذي", benefit: "يرضي الله عنه"),
    Zikr(text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ", count: 3, category: "morning", reference: "مسلم", benefit: "مكفرات الذنوب"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا صَالِحًا", count: 1, category: "morning", reference: "ابن ماجه", benefit: "طلب العلم والرزق والعمل الصالح"),
    Zikr(text: "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ", count: 10, category: "morning", reference: "البخاري", benefit: "الصلاة على النبي"),
    Zikr(text: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", count: 3, category: "morning", reference: "الترمذي", benefit: "الاستعاذة بكلمات الله التامات"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ الْهَمِّ وَالْحَزَنِ، وَأَعُوذُ بِكَ مِنْ الْعَجْزِ وَالْكَسَلِ، وَأَعُوذُ بِكَ مِنْ غَلَبَةِ الدَّيْنِ وَقَهْرِ الرِّجَالِ", count: 1, category: "morning", reference: "أبو داود", benefit: "الاستعاذة من الهم والحزن والعجز والكسل"),
  ];

  // Evening Azkar
  static final List<Zikr> _eveningAzkar = [
    Zikr(text: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ", count: 1, category: "evening", reference: "متفق عليه", benefit: "تنبيت النعمة"),
    Zikr(text: "اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ", count: 1, category: "evening", reference: "الترمذي", benefit: "دفع البلاء"),
    Zikr(text: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", count: 3, category: "evening", reference: "الترمذي", benefit: "الاستعاذة من شر كل شيء"),
    Zikr(text: "اللَّهُمَّ أَعْتِقْنِي مِنْ عَذَابِ النَّارِ", count: 7, category: "evening", reference: "أحمد", benefit: "الاستعاذة من عذاب النار"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ خِزْيِ الدُّنْيَا وَعَذَابِ الْآخِرَةِ", count: 1, category: "evening", reference: "الشافعي", benefit: "الاستعاذة من خزي الدنيا وعذاب الآخرة"),
    Zikr(text: "إِلَهِي أَعُوذُ بِرِضَاكَ مِنْ سَخَطِكَ، وَبِمُعَافَاتِكَ مِنْ عُقُوبَاتِكَ، وَأَعُوذُ بِكَ مِنْكَ لَا أُحْصِي ثَنَاءً عَلَيْكَ أَنْتَ كَمَا أَثْنَيْتَ عَلَى نَفْسِكَ", count: 1, category: "evening", reference: "ابن السني", benefit: "الاستعاذة بسخط الله وعقوباته"),
    Zikr(text: "اللَّهُمَّ اجْعَلْنِي مِمَّنْ تَقَبَّلَ مِنْهُ الصَّالِحَاتِ وَاجْعَلْهُ مِمَّنْ يُدْخِلُهُ الْجَنَّةَ بِغَيْرِ حِسَابٍ", count: 1, category: "evening", reference: "الترمذي", benefit: "دخول الجنة بدون حساب"),
    Zikr(text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ سُبْحَانَ اللَّهِ الْعَظِيمِ", count: 100, category: "evening", reference: "البخاري", benefit: "مئة حسنة"),
    Zikr(text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", count: 100, category: "evening", reference: "البخاري", benefit: "مئة حسنة وعشرون حسنة"),
    Zikr(text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", count: 100, category: "evening", reference: "البخاري", benefit: "مغفرة الذنوب"),
  ];

  // Sleep Azkar
  static final List<Zikr> _sleepAzkar = [
    Zikr(text: "بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي، وَبِكَ أَرْفَعُهُ، فَإِنْ أَمْسَكْتَ نَفْسِي فَارْحَمْهَا، وَإِنْ أَرْسَلْتَهَا فَاحْفَظْهَا", count: 1, category: "sleep", reference: "البخاري", benefit: "حفظ النفس أثناء النوم"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَوَجَّهْتُ وَجْهِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ", count: 1, category: "sleep", reference: "البخاري", benefit: "التوكل على الله"),
    Zikr(text: "اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ", count: 1, category: "sleep", reference: "الترمذي", benefit: "الاستعاذة من عذاب يوم القيامة"),
    Zikr(text: "بِسْمِ اللَّهِ تَرَكْتُ ظَهْرِي", count: 1, category: "sleep", reference: "أبو داود", benefit: "حفظ الظهر"),
    Zikr(text: "أَعُوذُ بِعِزَّةِ اللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ", count: 1, category: "sleep", reference: "أبو داود", benefit: "الاستعاذة من الشر"),
    Zikr(text: "اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ", count: 1, category: "sleep", reference: "النسائي", benefit: "المساعدة على الذكر والشكر"),
    Zikr(text: "سُبْحَانَ اللَّهِ ثَلَاثًا وَثَلَاثِينَ مَرَّةً، وَالْحَمْدُ لِلَّهِ ثَلَاثًا وَثَلَاثِينَ مَرَّةً، وَاللَّهُ أَكْبَرُ أَرْبَعًا وَثَلَاثِينَ مَرَّةً", count: 1, category: "sleep", reference: "البخاري", benefit: "التسبيح قبل النوم"),
  ];

  // Tasbih Azkar
  static final List<Zikr> _tasbihAzkar = [
    Zikr(text: "سُبْحَانَ اللَّهِ", count: 100, category: "tasbih", reference: "متفق عليه", benefit: "مئة حسنة"),
    Zikr(text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", count: 100, category: "tasbih", reference: "مسلم", benefit: "مئة حسنة ومئة حسنة"),
    Zikr(text: "سُبْحَانَ اللَّهِ الْعَظِيمِ", count: 100, category: "tasbih", reference: "البخاري", benefit: "مئة حسنة"),
    Zikr(text: "لَا إِلَهَ إِلَّا اللَّهُ", count: 100, category: "tasbih", reference: "البخاري", benefit: "مئة حسنة"),
    Zikr(text: "اللَّهُ أَكْبَرُ", count: 100, category: "tasbih", reference: "البخاري", benefit: "مئة حسنة"),
    Zikr(text: "الْحَمْدُ لِلَّهِ", count: 100, category: "tasbih", reference: "البخاري", benefit: "مئة حسنة"),
    Zikr(text: "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", count: 100, category: "tasbih", reference: "البخاري", benefit: "مئة حسنة"),
    Zikr(text: "سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَلَا إِلَهَ إِلَّا اللَّهُ وَاللَّهُ أَكْبَرُ", count: 33, category: "tasbih", reference: "البخاري", benefit: "مئة حسنة"),
  ];

  // After Prayer Azkar
  static final List<Zikr> _afterPrayerAzkar = [
    Zikr(text: "أَسْتَغْفِرُ اللَّهَ", count: 3, category: "afterPrayer", reference: "مسلم", benefit: "مغفرة الذنوب"),
    Zikr(text: "اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ", count: 1, category: "afterPrayer", reference: "مسلم", benefit: "كمال الله والسلام"),
    Zikr(text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", count: 1, category: "afterPrayer", reference: "الترمذي", benefit: "أجر عظيم"),
    Zikr(text: "سُبْحَانَ رَبِّكَ رَبِّ الْعِزَّةِ عَمَّا يَصِفُونَ", count: 3, category: "afterPrayer", reference: "الصافات 180", benefit: "تنزيه الله"),
    Zikr(text: "وَسَلَامٌ عَلَى الْمُرْسَلِينَ", count: 3, category: "afterPrayer", reference: "الصافات 181", benefit: "السلام على الأنبياء"),
    Zikr(text: "وَالْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ", count: 3, category: "afterPrayer", reference: "الفاتحة 2", benefit: "الحمد لله"),
    Zikr(text: "اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ، وَلَا مُعْطِيَ لِمَا مَنَعْتَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ", count: 1, category: "afterPrayer", reference: "البخاري", benefit: "الاستعاذة من فقر"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ عَذَابِ جَهَنَّمَ، وَأَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، وَأَعُوذُ بِكَ مِنْ فِتْنَةِ الْمَسِيحِ الدَّجَّالِ، وَأَعُوذُ بِكَ مِنْ فِتَنِ الْحَيَاةِ وَالْمَمَاتِ", count: 1, category: "afterPrayer", reference: "مسلم", benefit: "الاستعاذة من كل الفتن"),
    Zikr(text: "اللَّهُمَّ اجْعَلْ فِي قَلْبِي نُورًا، وَفِي بَصَرِي نُورًا، وَفِي سَمْعِي نُورًا، وَعَنْ يَمِينِي نُورًا، وَعَنْ يَسَارِي نُورًا، وَمِنْ فَوْقِي نُورًا، وَمِنْ تَحْتِي نُورًا، وَأَمَامِي نُورًا، وَخَلْفِي نُورًا، وَاجْعَلْ لِي نُورًا", count: 1, category: "afterPrayer", reference: "الترمذي", benefit: "نور في القلب والبصر والسمع"),
  ];

  // General Azkar
  static final List<Zikr> _generalAzkar = [
    Zikr(text: "لَا إِلَهَ إِلَّا اللَّهُ مُحَمَّدٌ رَسُولُ اللَّهِ", count: 100, category: "general", reference: "البخاري", benefit: "مئة حسنة"),
    Zikr(text: "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ", count: 100, category: "general", reference: "البخاري", benefit: "الصلاة على النبي"),
    Zikr(text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ سُبْحَانَ اللَّهِ الْعَظِيمِ", count: 100, category: "general", reference: "البخاري", benefit: "مئة حسنة"),
    Zikr(text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", count: 100, category: "general", reference: "البخاري", benefit: "مئة حسنة وعشرون"),
    Zikr(text: "الْحَمْدُ لِلَّهِ حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ", count: 100, category: "general", reference: "البخاري", benefit: "حمد كثير"),
    Zikr(text: "اللَّهُمَّ رَبَّ جَبْرَائِيلَ وَمِيكَائِيلَ وَإِسْرَافِيلَ، أَعِذْنِي مِنْ عَذَابِكَ وَمِنْ عَذَابِ الْقَبْرِ", count: 1, category: "general", reference: "الترمذي", benefit: "الاستعاذة من عذاب القبر"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي وَشَرِّ الشَّيْطَانِ الرَّجِيمِ", count: 1, category: "general", reference: "الترمذي", benefit: "الاستعاذة من الشر"),
    Zikr(text: "حَسْبِي اللَّهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ", count: 7, category: "general", reference: "الترمذي", benefit: "يكفيك كل شيء"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعِفَافَ وَالْغِنَى", count: 1, category: "general", reference: "مسلم", benefit: "طلب الهدي والتقى والعفاف والغنى"),
    Zikr(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ زَوَالِ نِعْمَتِكَ، وَتَحَوُّلِ عَافِيَتِكَ، وَفُجَاجَةِ نِقْمَتِكَ، وَجَمِيعِ سَخَطِكَ", count: 1, category: "general", reference: "مسلم", benefit: "الاستعاذة من زوال النعمة"),
  ];
}

