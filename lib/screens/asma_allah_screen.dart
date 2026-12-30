import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFC5A059);
const _kAccentL    = Color(0xFFE8C87A);

class AsmaAllahScreen extends StatefulWidget {
  const AsmaAllahScreen({super.key});
  @override
  State<AsmaAllahScreen> createState() => _AsmaAllahScreenState();
}

class _AsmaAllahScreenState extends State<AsmaAllahScreen> {
  String _search = '';

  static const List<Map<String, String>> _names = [
    {'name': 'الله',                        'meaning': 'اسم الجلالة الأعظم'},
    {'name': 'الرَّحْمَن',                  'meaning': 'ذو الرحمة الواسعة'},
    {'name': 'الرَّحِيم',                   'meaning': 'الكثير الرحمة بالمؤمنين'},
    {'name': 'الْمَلِك',                    'meaning': 'المالك لجميع الأشياء'},
    {'name': 'الْقُدُّوس',                  'meaning': 'المنزّه عن كل عيب'},
    {'name': 'السَّلَام',                   'meaning': 'الذي سلم من كل آفة'},
    {'name': 'الْمُؤْمِن',                  'meaning': 'الذي يؤمّن عباده من عذابه'},
    {'name': 'الْمُهَيْمِن',                'meaning': 'الرقيب الحافظ على كل شيء'},
    {'name': 'الْعَزِيز',                   'meaning': 'الغالب الذي لا يُقهر'},
    {'name': 'الْجَبَّار',                  'meaning': 'القاهر فوق عباده'},
    {'name': 'الْمُتَكَبِّر',               'meaning': 'المتعظّم عن كل سوء'},
    {'name': 'الْخَالِق',                   'meaning': 'الموجِد للأشياء من العدم'},
    {'name': 'الْبَارِئ',                   'meaning': 'المنشئ للأشياء بلا مثال'},
    {'name': 'الْمُصَوِّر',                 'meaning': 'الذي يُصوّر الخلق كيف يشاء'},
    {'name': 'الْغَفَّار',                  'meaning': 'كثير المغفرة والغفران'},
    {'name': 'الْقَهَّار',                  'meaning': 'الغالب لكل شيء'},
    {'name': 'الْوَهَّاب',                  'meaning': 'كثير العطاء والهبات'},
    {'name': 'الرَّزَّاق',                  'meaning': 'الذي يرزق جميع خلقه'},
    {'name': 'الْفَتَّاح',                  'meaning': 'الذي يفتح أبواب الرحمة'},
    {'name': 'الْعَلِيم',                   'meaning': 'الذي يعلم كل شيء'},
    {'name': 'الْقَابِض',                   'meaning': 'الذي يقبض الأرزاق والأرواح'},
    {'name': 'الْبَاسِط',                   'meaning': 'الذي يبسط الرزق لمن يشاء'},
    {'name': 'الْخَافِض',                   'meaning': 'الذي يخفض الجبابرة'},
    {'name': 'الرَّافِع',                   'meaning': 'الذي يرفع المؤمنين'},
    {'name': 'الْمُعِز',                    'meaning': 'الذي يُعز من يشاء'},
    {'name': 'الْمُذِل',                    'meaning': 'الذي يُذل من يشاء'},
    {'name': 'السَّمِيع',                   'meaning': 'الذي يسمع كل الأصوات'},
    {'name': 'الْبَصِير',                   'meaning': 'الذي يرى كل شيء'},
    {'name': 'الْحَكَم',                    'meaning': 'الحاكم العادل'},
    {'name': 'الْعَدْل',                    'meaning': 'العادل في قضائه'},
    {'name': 'اللَّطِيف',                   'meaning': 'الرفيق بعباده'},
    {'name': 'الْخَبِير',                   'meaning': 'العالم بخفايا الأمور'},
    {'name': 'الْحَلِيم',                   'meaning': 'الذي لا يُعجّل بالعقوبة'},
    {'name': 'الْعَظِيم',                   'meaning': 'الموصوف بصفات العظمة'},
    {'name': 'الْغَفُور',                   'meaning': 'كثير المغفرة'},
    {'name': 'الشَّكُور',                   'meaning': 'يشكر القليل ويثيب عليه'},
    {'name': 'الْعَلِيّ',                   'meaning': 'المتعالي فوق خلقه'},
    {'name': 'الْكَبِير',                   'meaning': 'الكبير في ذاته وصفاته'},
    {'name': 'الْحَفِيظ',                   'meaning': 'الحافظ لكل شيء'},
    {'name': 'الْمُقِيت',                   'meaning': 'الذي يُقيت كل موجود'},
    {'name': 'الْحَسِيب',                   'meaning': 'الكافي لعباده'},
    {'name': 'الْجَلِيل',                   'meaning': 'ذو الجلال والعظمة'},
    {'name': 'الْكَرِيم',                   'meaning': 'الكثير الكرم والعطاء'},
    {'name': 'الرَّقِيب',                   'meaning': 'المراقب لكل الأشياء'},
    {'name': 'الْمُجِيب',                   'meaning': 'المجيب لدعاء عباده'},
    {'name': 'الْوَاسِع',                   'meaning': 'الواسع الرحمة والعلم'},
    {'name': 'الْحَكِيم',                   'meaning': 'الحكيم في أفعاله'},
    {'name': 'الْوَدُود',                   'meaning': 'المحب لعباده المؤمنين'},
    {'name': 'الْمَجِيد',                   'meaning': 'الرفيع القدر والشرف'},
    {'name': 'الْبَاعِث',                   'meaning': 'الذي يبعث الخلق يوم القيامة'},
    {'name': 'الشَّهِيد',                   'meaning': 'الحاضر في كل مكان'},
    {'name': 'الْحَق',                      'meaning': 'الثابت الوجود'},
    {'name': 'الْوَكِيل',                   'meaning': 'الكافي بعباده'},
    {'name': 'الْقَوِي',                    'meaning': 'الشديد القوة'},
    {'name': 'الْمَتِين',                   'meaning': 'الشديد في قوته'},
    {'name': 'الْوَلِي',                    'meaning': 'الناصر لعباده المؤمنين'},
    {'name': 'الْحَمِيد',                   'meaning': 'المحمود في أفعاله'},
    {'name': 'الْمُحْصِي',                  'meaning': 'العالم بعدد الأشياء'},
    {'name': 'الْمُبْدِئ',                  'meaning': 'الذي بدأ الخلق'},
    {'name': 'الْمُعِيد',                   'meaning': 'الذي يُعيد الخلق بعد الموت'},
    {'name': 'الْمُحْيِي',                  'meaning': 'الذي يُحيي الأموات'},
    {'name': 'الْمُمِيت',                   'meaning': 'الذي يُميت الأحياء'},
    {'name': 'الْحَي',                      'meaning': 'الدائم الحياة'},
    {'name': 'الْقَيُّوم',                  'meaning': 'القائم بنفسه المقيم لغيره'},
    {'name': 'الْوَاجِد',                   'meaning': 'الغني الذي لا يفتقر'},
    {'name': 'الْمَاجِد',                   'meaning': 'الكريم الواسع الكرم'},
    {'name': 'الْوَاحِد',                   'meaning': 'المنفرد بالوحدانية'},
    {'name': 'الأَحَد',                     'meaning': 'الفرد الذي لا مثيل له'},
    {'name': 'الصَّمَد',                    'meaning': 'الذي تصمد إليه الخلائق'},
    {'name': 'الْقَادِر',                   'meaning': 'الذي يقدر على كل شيء'},
    {'name': 'الْمُقْتَدِر',                'meaning': 'التام القدرة'},
    {'name': 'الْمُقَدِّم',                 'meaning': 'الذي يُقدّم ما شاء'},
    {'name': 'الْمُؤَخِّر',                 'meaning': 'الذي يُؤخّر ما شاء'},
    {'name': 'الأَوَّل',                    'meaning': 'السابق لكل شيء'},
    {'name': 'الآخِر',                      'meaning': 'الباقي بعد فناء كل شيء'},
    {'name': 'الظَّاهِر',                   'meaning': 'الظاهر بدلائله'},
    {'name': 'الْبَاطِن',                   'meaning': 'الخفي عن إدراك الخلق'},
    {'name': 'الْوَالِي',                   'meaning': 'المتولي أمور الخلق'},
    {'name': 'الْمُتَعَالِي',               'meaning': 'المتنزّه عن صفات الخلق'},
    {'name': 'الْبَر',                      'meaning': 'الكثير الإحسان'},
    {'name': 'التَّوَّاب',                  'meaning': 'الكثير قبول التوبة'},
    {'name': 'الْمُنْتَقِم',                'meaning': 'الذي ينتقم من أعدائه'},
    {'name': 'الْعَفُو',                    'meaning': 'الكثير العفو والمسامحة'},
    {'name': 'الرَّؤوف',                    'meaning': 'الشديد الرحمة'},
    {'name': 'مَالِك الْمُلْك',             'meaning': 'المالك لجميع الملك'},
    {'name': 'ذُو الْجَلَالِ وَالإِكْرَام', 'meaning': 'صاحب العظمة والكرم'},
    {'name': 'الْمُقْسِط',                  'meaning': 'العادل في حكمه'},
    {'name': 'الْجَامِع',                   'meaning': 'الذي يجمع الخلق للقيامة'},
    {'name': 'الْغَنِي',                    'meaning': 'المستغني عن كل شيء'},
    {'name': 'الْمُغْنِي',                  'meaning': 'الذي يُغني من يشاء'},
    {'name': 'الْمَانِع',                   'meaning': 'الذي يمنع ما يشاء'},
    {'name': 'الضَّار',                     'meaning': 'الذي يُنزل الضر بمن يشاء'},
    {'name': 'النَّافِع',                   'meaning': 'الذي يُنزل النفع بمن يشاء'},
    {'name': 'النُّور',                     'meaning': 'المنير للسماوات والأرض'},
    {'name': 'الْهَادِي',                   'meaning': 'الذي يهدي من يشاء'},
    {'name': 'الْبَدِيع',                   'meaning': 'الذي أبدع الخلق بغير مثال'},
    {'name': 'الْبَاقِي',                   'meaning': 'الدائم الباقي'},
    {'name': 'الْوَارِث',                   'meaning': 'الذي يرث الأرض ومن عليها'},
    {'name': 'الرَّشِيد',                   'meaning': 'الموصل إلى الغاية بالحكمة'},
    {'name': 'الصَّبُور',                   'meaning': 'الذي لا يُعاجل بالعقوبة'},
  ];

  List<Map<String, String>> get _filtered {
    if (_search.isEmpty) return _names;
    final q = _search.trim().toLowerCase();
    return _names.where((n) =>
        n['name']!.contains(q) ||
        n['meaning']!.toLowerCase().contains(q)).toList();
  }

  void _copyName(Map<String, String> item) {
    Clipboard.setData(ClipboardData(
        text: '${item['name']} — ${item['meaning']}'));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Row(children: [
        Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
        SizedBox(width: 8),
        Text('تم نسخ الاسم'),
      ]),
      backgroundColor: _kPrimary,
      duration: const Duration(milliseconds: 1400),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
      extendBodyBehindAppBar: true,
      drawer: const AppDrawer(),
      bottomNavigationBar: const BottomNavBar(currentIndex: -1),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── SliverAppBar ──
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            floating: false,
            elevation: 0,
            backgroundColor: _kPrimary,
            systemOverlayStyle: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
            ),
            leading: Builder(builder: (ctx) => IconButton(
              icon: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.menu_rounded, color: Colors.white, size: 20),
              ),
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            )),
            title: const Text('أسماء الله الحسنى',
                style: TextStyle(fontFamily: 'Amiri', fontSize: 22,
                    fontWeight: FontWeight.bold, color: Colors.white)),
            centerTitle: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(fit: StackFit.expand, children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [const Color(0xFF0a2218), _kPrimary]
                          : [_kPrimary, _kPrimaryMid],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                  ),
                ),
                CustomPaint(painter: _AsmaPatternPainter()),
                // Verse
                Positioned(
                  bottom: 54, left: 20, right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: _kAccent.withOpacity(0.3), width: 1),
                    ),
                    child: const Text(
                      '﴾ وَلِلَّهِ الْأَسْمَاءُ الْحُسْنَى فَادْعُوهُ بِهَا ﴿',
                      style: TextStyle(fontFamily: 'Amiri', fontSize: 17,
                          color: _kAccentL, height: 1.8),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                // count pill
                Positioned(
                  bottom: 16, left: 0, right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: _kAccent.withOpacity(0.25), width: 1),
                      ),
                      child: Text(
                        _search.isEmpty
                            ? '${_names.length} اسم'
                            : '${filtered.length} من ${_names.length}',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ]),
            ),
          ),

          // ── Search bar ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.2 : 0.06),
                      blurRadius: 12, offset: const Offset(0, 3)),
                  ],
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن اسم أو معنى...',
                    hintStyle: TextStyle(
                        color: isDark ? Colors.grey[600] : Colors.grey[400],
                        fontSize: 14),
                    filled: true,
                    fillColor: Colors.transparent,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: _kAccent, size: 22),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                ),
              ),
            ),
          ),

          // ── Grid ──
          if (filtered.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Text('لا نتائج',
                    style: TextStyle(color: Colors.grey, fontSize: 15)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final item = filtered[i];
                    final num  = _names.indexOf(item) + 1;
                    return _AsmaCard(
                      item: item,
                      number: num,
                      isDark: isDark,
                      onLongPress: () => _copyName(item),
                    );
                  },
                  childCount: filtered.length,
                ),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.25,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Card
// ─────────────────────────────────────────────
class _AsmaCard extends StatelessWidget {
  final Map<String, String> item;
  final int             number;
  final bool            isDark;
  final VoidCallback    onLongPress;

  const _AsmaCard({
    required this.item, required this.number,
    required this.isDark, required this.onLongPress,
  });

  static const List<List<Color>> _gradients = [
    [Color(0xFF1b4332), Color(0xFF2d6a4f)],
    [Color(0xFF0d3b6e), Color(0xFF1565c0)],
    [Color(0xFF4a1a6e), Color(0xFF7b1fa2)],
    [Color(0xFF5d2906), Color(0xFFbf360c)],
    [Color(0xFF006064), Color(0xFF00838f)],
    [Color(0xFF880e4f), Color(0xFFc2185b)],
    [Color(0xFF33691e), Color(0xFF558b2f)],
    [Color(0xFF37474f), Color(0xFF546e7a)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _gradients[(number - 1) % _gradients.length];

    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: colors[0].withOpacity(0.3),
              blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Stack(children: [
          // bg circles
          Positioned(right: -14, top: -14,
              child: Container(width: 70, height: 70,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.07)))),
          Positioned(left: -10, bottom: -16,
              child: Container(width: 55, height: 55,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.04)))),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // number
                Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    width: 26, height: 26,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Center(child: Text('$number',
                        style: const TextStyle(color: Colors.white,
                            fontSize: 10, fontWeight: FontWeight.w800))),
                  ),
                ),

                // name
                Text(item['name']!,
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black26, blurRadius: 6)],
                    ),
                    textAlign: TextAlign.center),

                // meaning
                Text(item['meaning']!,
                    style: TextStyle(
                        fontSize: 10.5,
                        color: Colors.white.withOpacity(0.7),
                        height: 1.4),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _AsmaPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(Offset(size.width, size.height), i * 55.0, p);
    }
    final rng = Random(12);
    final dp  = Paint()..color = Colors.white.withOpacity(0.06);
    for (int i = 0; i < 20; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 1.5 + 0.4, dp);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
