import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

class AsmaAllahScreen extends StatefulWidget {
  const AsmaAllahScreen({super.key});

  @override
  State<AsmaAllahScreen> createState() => _AsmaAllahScreenState();
}

class _AsmaAllahScreenState extends State<AsmaAllahScreen> {
  String _search = '';

  static const List<Map<String, String>> _names = [
    {'name': 'الله', 'meaning': 'اسم الجلالة الأعظم'},
    {'name': 'الرَّحْمَن', 'meaning': 'ذو الرحمة الواسعة التي تشمل الخلق جميعاً'},
    {'name': 'الرَّحِيم', 'meaning': 'الكثير الرحمة بالمؤمنين'},
    {'name': 'الْمَلِك', 'meaning': 'المالك لجميع الأشياء'},
    {'name': 'الْقُدُّوس', 'meaning': 'المنزّه عن كل عيب ونقص'},
    {'name': 'السَّلَام', 'meaning': 'الذي سلم من كل عيب وآفة'},
    {'name': 'الْمُؤْمِن', 'meaning': 'الذي يؤمّن عباده من عذابه'},
    {'name': 'الْمُهَيْمِن', 'meaning': 'الرقيب الحافظ على كل شيء'},
    {'name': 'الْعَزِيز', 'meaning': 'الغالب الذي لا يُقهر'},
    {'name': 'الْجَبَّار', 'meaning': 'القاهر فوق عباده'},
    {'name': 'الْمُتَكَبِّر', 'meaning': 'المتعظّم عن كل سوء'},
    {'name': 'الْخَالِق', 'meaning': 'الموجِد للأشياء من العدم'},
    {'name': 'الْبَارِئ', 'meaning': 'المنشئ للأشياء بلا مثال سابق'},
    {'name': 'الْمُصَوِّر', 'meaning': 'الذي يُصوّر الخلق كيف يشاء'},
    {'name': 'الْغَفَّار', 'meaning': 'كثير المغفرة والغفران'},
    {'name': 'الْقَهَّار', 'meaning': 'الغالب لكل شيء'},
    {'name': 'الْوَهَّاب', 'meaning': 'كثير العطاء والهبات'},
    {'name': 'الرَّزَّاق', 'meaning': 'الذي يرزق جميع خلقه'},
    {'name': 'الْفَتَّاح', 'meaning': 'الذي يفتح أبواب الرزق والرحمة'},
    {'name': 'الْعَلِيم', 'meaning': 'الذي يعلم كل شيء'},
    {'name': 'الْقَابِض', 'meaning': 'الذي يقبض الأرزاق والأرواح'},
    {'name': 'الْبَاسِط', 'meaning': 'الذي يبسط الرزق لمن يشاء'},
    {'name': 'الْخَافِض', 'meaning': 'الذي يخفض الجبابرة'},
    {'name': 'الرَّافِع', 'meaning': 'الذي يرفع المؤمنين'},
    {'name': 'الْمُعِز', 'meaning': 'الذي يُعز من يشاء'},
    {'name': 'الْمُذِل', 'meaning': 'الذي يُذل من يشاء'},
    {'name': 'السَّمِيع', 'meaning': 'الذي يسمع كل الأصوات'},
    {'name': 'الْبَصِير', 'meaning': 'الذي يرى كل شيء'},
    {'name': 'الْحَكَم', 'meaning': 'الحاكم العادل'},
    {'name': 'الْعَدْل', 'meaning': 'العادل في قضائه'},
    {'name': 'اللَّطِيف', 'meaning': 'الرفيق بعباده'},
    {'name': 'الْخَبِير', 'meaning': 'العالم بخفايا الأمور'},
    {'name': 'الْحَلِيم', 'meaning': 'الذي لا يُعجّل بالعقوبة'},
    {'name': 'الْعَظِيم', 'meaning': 'الموصوف بصفات العظمة'},
    {'name': 'الْغَفُور', 'meaning': 'كثير المغفرة'},
    {'name': 'الشَّكُور', 'meaning': 'الذي يشكر القليل ويثيب عليه'},
    {'name': 'الْعَلِيّ', 'meaning': 'المتعالي فوق خلقه'},
    {'name': 'الْكَبِير', 'meaning': 'الكبير في ذاته وصفاته'},
    {'name': 'الْحَفِيظ', 'meaning': 'الحافظ لكل شيء'},
    {'name': 'الْمُقِيت', 'meaning': 'الذي يُقيت كل موجود'},
    {'name': 'الْحَسِيب', 'meaning': 'الكافي لعباده'},
    {'name': 'الْجَلِيل', 'meaning': 'ذو الجلال والعظمة'},
    {'name': 'الْكَرِيم', 'meaning': 'الكثير الكرم والعطاء'},
    {'name': 'الرَّقِيب', 'meaning': 'المراقب لكل الأشياء'},
    {'name': 'الْمُجِيب', 'meaning': 'المجيب لدعاء عباده'},
    {'name': 'الْوَاسِع', 'meaning': 'الواسع الرحمة والعلم'},
    {'name': 'الْحَكِيم', 'meaning': 'الحكيم في أفعاله وأقواله'},
    {'name': 'الْوَدُود', 'meaning': 'المحب لعباده المؤمنين'},
    {'name': 'الْمَجِيد', 'meaning': 'الرفيع القدر والشرف'},
    {'name': 'الْبَاعِث', 'meaning': 'الذي يبعث الخلق يوم القيامة'},
    {'name': 'الشَّهِيد', 'meaning': 'الحاضر في كل مكان'},
    {'name': 'الْحَق', 'meaning': 'الثابت الوجود'},
    {'name': 'الْوَكِيل', 'meaning': 'الكافي بعباده'},
    {'name': 'الْقَوِي', 'meaning': 'الشديد القوة'},
    {'name': 'الْمَتِين', 'meaning': 'الشديد في قوته'},
    {'name': 'الْوَلِي', 'meaning': 'الناصر لعباده المؤمنين'},
    {'name': 'الْحَمِيد', 'meaning': 'المحمود في أفعاله'},
    {'name': 'الْمُحْصِي', 'meaning': 'العالم بعدد الأشياء'},
    {'name': 'الْمُبْدِئ', 'meaning': 'الذي بدأ الخلق'},
    {'name': 'الْمُعِيد', 'meaning': 'الذي يُعيد الخلق بعد الموت'},
    {'name': 'الْمُحْيِي', 'meaning': 'الذي يُحيي الأموات'},
    {'name': 'الْمُمِيت', 'meaning': 'الذي يُميت الأحياء'},
    {'name': 'الْحَي', 'meaning': 'الدائم الحياة'},
    {'name': 'الْقَيُّوم', 'meaning': 'القائم بنفسه المقيم لغيره'},
    {'name': 'الْوَاجِد', 'meaning': 'الغني الذي لا يفتقر'},
    {'name': 'الْمَاجِد', 'meaning': 'الكريم الواسع الكرم'},
    {'name': 'الْوَاحِد', 'meaning': 'المنفرد بالوحدانية'},
    {'name': 'الأَحَد', 'meaning': 'الفرد الذي لا مثيل له'},
    {'name': 'الصَّمَد', 'meaning': 'الذي تصمد إليه الخلائق في حوائجها'},
    {'name': 'الْقَادِر', 'meaning': 'الذي يقدر على كل شيء'},
    {'name': 'الْمُقْتَدِر', 'meaning': 'التام القدرة'},
    {'name': 'الْمُقَدِّم', 'meaning': 'الذي يُقدّم ما شاء'},
    {'name': 'الْمُؤَخِّر', 'meaning': 'الذي يُؤخّر ما شاء'},
    {'name': 'الأَوَّل', 'meaning': 'السابق لكل شيء'},
    {'name': 'الآخِر', 'meaning': 'الباقي بعد فناء كل شيء'},
    {'name': 'الظَّاهِر', 'meaning': 'الظاهر بدلائله'},
    {'name': 'الْبَاطِن', 'meaning': 'الخفي عن إدراك الخلق'},
    {'name': 'الْوَالِي', 'meaning': 'المتولي أمور الخلق'},
    {'name': 'الْمُتَعَالِي', 'meaning': 'المتنزّه عن صفات الخلق'},
    {'name': 'الْبَر', 'meaning': 'الكثير الإحسان'},
    {'name': 'التَّوَّاب', 'meaning': 'الكثير قبول التوبة'},
    {'name': 'الْمُنْتَقِم', 'meaning': 'الذي ينتقم من أعدائه'},
    {'name': 'الْعَفُو', 'meaning': 'الكثير العفو والمسامحة'},
    {'name': 'الرَّؤوف', 'meaning': 'الشديد الرحمة'},
    {'name': 'مَالِك الْمُلْك', 'meaning': 'المالك لجميع الملك'},
    {'name': 'ذُو الْجَلَالِ وَالإِكْرَام', 'meaning': 'صاحب العظمة والكرم'},
    {'name': 'الْمُقْسِط', 'meaning': 'العادل في حكمه'},
    {'name': 'الْجَامِع', 'meaning': 'الذي يجمع الخلق ليوم القيامة'},
    {'name': 'الْغَنِي', 'meaning': 'المستغني عن كل شيء'},
    {'name': 'الْمُغْنِي', 'meaning': 'الذي يُغني من يشاء'},
    {'name': 'الْمَانِع', 'meaning': 'الذي يمنع ما يشاء'},
    {'name': 'الضَّار', 'meaning': 'الذي يُنزل الضر بمن يشاء'},
    {'name': 'النَّافِع', 'meaning': 'الذي يُنزل النفع بمن يشاء'},
    {'name': 'النُّور', 'meaning': 'المنير للسماوات والأرض'},
    {'name': 'الْهَادِي', 'meaning': 'الذي يهدي من يشاء'},
    {'name': 'الْبَدِيع', 'meaning': 'الذي أبدع الخلق بغير مثال'},
    {'name': 'الْبَاقِي', 'meaning': 'الدائم الباقي'},
    {'name': 'الْوَارِث', 'meaning': 'الذي يرث الأرض ومن عليها'},
    {'name': 'الرَّشِيد', 'meaning': 'الموصل إلى الغاية في الحكمة'},
    {'name': 'الصَّبُور', 'meaning': 'الذي لا يُعاجل بالعقوبة'},
  ];

  List<Map<String, String>> get _filtered {
    if (_search.isEmpty) return _names;
    final q = _search.trim().toLowerCase();
    return _names
        .where((n) =>
            n['name']!.contains(q) ||
            n['meaning']!.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF121212) : const Color(0xFFF9F7F2),
      appBar: AppBar(
        title: const Text('أسماء الله الحسنى',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: const Color(0xFF1b4332),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
              color: isDark ? Colors.grey[800] : Colors.grey[300], height: 1),
        ),
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          // ===== Header =====
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1b4332), Color(0xFF2d6a4f)],
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                const Text(
                  '﴾ وَلِلَّهِ الْأَسْمَاءُ الْحُسْنَى فَادْعُوهُ بِهَا ﴿',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 18,
                      color: Color(0xFFC5A059),
                      height: 1.8),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  '${filtered.length} اسم',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 14),
                // Search
                TextField(
                  onChanged: (v) => setState(() => _search = v),
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن اسم...',
                    hintStyle: const TextStyle(color: Colors.grey),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF2A2A2A)
                        : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.search,
                        color: Color(0xFF1b4332)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                ),
              ],
            ),
          ),

          // ===== Grid =====
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('لا نتائج'))
                : GridView.builder(
                    padding: const EdgeInsets.all(14),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.3,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final num = _names.indexOf(item) + 1;
                      return GestureDetector(
                        onLongPress: () {
                          Clipboard.setData(ClipboardData(
                              text:
                                  '${item['name']} - ${item['meaning']}'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('تم نسخ الاسم'),
                              backgroundColor: const Color(0xFF1b4332),
                              duration: const Duration(seconds: 1),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2A2A2A)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withOpacity(isDark ? 0.2 : 0.05),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // رقم الاسم
                              Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFC5A059),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '$num',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              // الاسم
                              Text(
                                item['name']!,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? const Color(0xFFC5A059)
                                      : const Color(0xFF1b4332),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 5),
                              // المعنى
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Text(
                                  item['meaning']!,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                    height: 1.4,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: -1),
    );
  }
}
