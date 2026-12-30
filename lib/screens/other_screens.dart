import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFC5A059);
const _kAccentL    = Color(0xFFE8C87A);

// ═══════════════════════════════════════════════
//  DuaaScreen
// ═══════════════════════════════════════════════
class DuaaScreen extends StatelessWidget {
  const DuaaScreen({super.key});

  static const List<Map<String, String>> _duaas = [
    {'title': 'دعاء الاستخارة',      'text': 'اللَّهُمَّ إِنِّي أَسْتَخِيرُكَ بِعِلْمِكَ، وَأَسْتَقْدِرُكَ بِقُدْرَتِكَ، وَأَسْأَلُكَ مِنْ فَضْلِكَ الْعَظِيمِ'},
    {'title': 'دعاء الهم والحزن',    'text': 'اللَّهُمَّ إِنِّي عَبْدُكَ، ابْنُ عَبْدِكَ، ابْنُ أَمَتِكَ، نَاصِيَتِي بِيَدِكَ، مَاضٍ فِيَّ حُكْمُكَ، عَدْلٌ فِيَّ قَضَاؤُكَ'},
    {'title': 'دعاء الكرب',          'text': 'لَا إِلَهَ إِلَّا اللَّهُ الْعَظِيمُ الْحَلِيمُ، لَا إِلَهَ إِلَّا اللَّهُ رَبُّ الْعَرْشِ الْعَظِيمِ'},
    {'title': 'دعاء الرزق',          'text': 'اللَّهُمَّ اكْفِنِي بِحَلَالِكَ عَنْ حَرَامِكَ، وَأَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ'},
    {'title': 'دعاء الشفاء',         'text': 'اللَّهُمَّ رَبَّ النَّاسِ، أَذْهِبِ الْبَأْسَ، اشْفِ أَنْتَ الشَّافِي، لَا شِفَاءَ إِلَّا شِفَاؤُكَ'},
    {'title': 'دعاء السفر',          'text': 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ، وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ'},
    {'title': 'دعاء دخول المنزل',    'text': 'اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ الْمَوْلَجِ وَخَيْرَ الْمَخْرَجِ، بِسْمِ اللَّهِ وَلَجْنَا، وَبِسْمِ اللَّهِ خَرَجْنَا'},
    {'title': 'دعاء الزواج',         'text': 'اللَّهُمَّ بَارِكْ لَهُمَا، وَبَارِكْ عَلَيْهِمَا، وَاجْمَعْ بَيْنَهُمَا فِي خَيْرٍ'},
    {'title': 'دعاء المطر',          'text': 'اللَّهُمَّ صَيِّبًا نَافِعًا'},
    {'title': 'دعاء الريح',          'text': 'اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَهَا، وَخَيْرَ مَا فِيهَا، وَخَيْرَ مَا أُرْسِلَتْ بِهِ'},
    {'title': 'دعاء المرض',          'text': 'اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي'},
    {'title': 'دعاء الخوف',          'text': 'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ زَلْزَلَةِ السَّاعَةِ، وَمِنْ زَلَّةِ الْأَقْدَامِ'},
    {'title': 'دعاء النجاح',         'text': 'اللَّهُمَّ إِنِّي أَسْأَلُكَ التَّوْفِيقَ وَالْهُدَى وَالصَّبْرَ وَالْعَفْوَ وَالْعَافِيَةَ'},
    {'title': 'دعاء طلب العلم',      'text': 'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا صَالِحًا'},
    {'title': 'دعاء التهجد',         'text': 'اللَّهُمَّ لَكَ الْحَمْدُ أَنْتَ نُورُ السَّمَاوَاتِ وَالْأَرْضِ'},
    {'title': 'دعاء السكينة',        'text': 'اللَّهُمَّ أَنْزِلْ عَلَيْنَا السَّكِينَةَ وَثَبِّتْ أَقْدَامَنَا'},
    {'title': 'دعاء البركة',         'text': 'اللَّهُمَّ بَارِكْ لَنَا فِي أَيَّامِنَا، وَزِدْنَا مِنْ فَضْلِكَ'},
    {'title': 'دعاء القنوت',         'text': 'اللَّهُمَّ إِنَّا نَسْأَلُكَ وَإِلَيْكَ نَتَوَجَّهُ، وَنَبْتَغِي الْمَغْفِرَةَ'},
    {'title': 'دعاء الفقر',          'text': 'اللَّهُمَّ لَا تُذَلِّلْنِي لِفَقْرٍ، وَلَا تَجْعَلْنِي لِرِذَالَةٍ'},
    {'title': 'دعاء الثبات',         'text': 'اللَّهُمَّ إِنِّي أَسْأَلُكَ الثَّبَاتَ فِي الْأَمْرِ وَالْعَزِيمَةَ عَلَى الرُّشْدِ'},
  ];

  static const List<List<Color>> _cardGradients = [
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
      extendBodyBehindAppBar: true,
      drawer: const AppDrawer(),
      bottomNavigationBar: const BottomNavBar(currentIndex: -1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Builder(builder: (ctx) => IconButton(
          icon: Container(width: 36, height: 36,
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.menu_rounded, color: Colors.white, size: 19)),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        )),
        title: const Text('الأدعية المأثورة',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
                fontWeight: FontWeight.bold, color: Colors.white,
                shadows: [Shadow(color: Colors.black26, blurRadius: 8)])),
        centerTitle: true,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // hero
          SliverToBoxAdapter(child: _buildHero(isDark, size)),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) {
                  final d = _duaas[i];
                  final colors = _cardGradients[i % _cardGradients.length];
                  return _DuaaCard(
                    title: d['title']!,
                    text: d['text']!,
                    index: i,
                    colors: colors,
                    isDark: isDark,
                  );
                },
                childCount: _duaas.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(bool isDark, Size size) {
    return Stack(children: [
      ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
        child: Container(
          width: double.infinity,
          height: size.height * 0.2,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF0a2218), _kPrimary]
                  : [_kPrimary, _kPrimaryMid],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
          ),
          child: CustomPaint(painter: _GenericHeroPainter()),
        ),
      ),
      SizedBox(
        height: size.height * 0.2,
        child: SafeArea(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _kAccent.withOpacity(0.3), width: 1),
              ),
              child: const Text(
                '﴾ وَقَالَ رَبُّكُمُ ادْعُونِي أَسْتَجِبْ لَكُمْ ﴿',
                style: TextStyle(fontFamily: 'Amiri', fontSize: 17,
                    color: _kAccentL, height: 1.8),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _DuaaCard extends StatelessWidget {
  final String title;
  final String text;
  final int index;
  final List<Color> colors;
  final bool isDark;

  const _DuaaCard({required this.title, required this.text,
      required this.index, required this.colors, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(isDark ? 0.2 : 0.055),
          blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // colored top strip
        Container(
          height: 4,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: colors),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(22)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // title row
            Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: colors),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(FontAwesomeIcons.handsPraying,
                    color: Colors.white, size: 15),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(title,
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF1a1a1a)))),
            ]),

            const SizedBox(height: 14),

            // dua text
            Text(text,
                style: TextStyle(fontFamily: 'Amiri', fontSize: 20,
                    height: 2.0,
                    color: isDark ? Colors.white.withOpacity(0.9)
                        : const Color(0xFF1a1a1a)),
                textAlign: TextAlign.justify,
                textDirection: TextDirection.rtl),

            const SizedBox(height: 10),

            // copy button
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  Clipboard.setData(ClipboardData(text: '$title\n\n$text'));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: const Row(children: [
                      Icon(Icons.check_circle_rounded,
                          color: Colors.white, size: 15),
                      SizedBox(width: 8),
                      Text('تم نسخ الدعاء'),
                    ]),
                    backgroundColor: colors[0],
                    duration: const Duration(milliseconds: 1400),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  ));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: colors[0].withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: colors[0].withOpacity(0.25), width: 1),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.copy_rounded, size: 13, color: colors[0]),
                    const SizedBox(width: 5),
                    Text('نسخ', style: TextStyle(
                        color: colors[0], fontSize: 12,
                        fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════
//  AboutScreen
// ═══════════════════════════════════════════════
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
      extendBodyBehindAppBar: true,
      drawer: const AppDrawer(),
      bottomNavigationBar: const BottomNavBar(currentIndex: -1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Builder(builder: (ctx) => IconButton(
          icon: Container(width: 36, height: 36,
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.menu_rounded, color: Colors.white, size: 19)),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        )),
        title: const Text('من نحن',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
                fontWeight: FontWeight.bold, color: Colors.white,
                shadows: [Shadow(color: Colors.black26, blurRadius: 8)])),
        centerTitle: true,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(children: [
          // hero
          Stack(children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(44),
                bottomRight: Radius.circular(44),
              ),
              child: Container(
                width: double.infinity,
                height: size.height * 0.35,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF0a2218), _kPrimary]
                        : [_kPrimary, _kPrimaryMid],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                ),
                child: CustomPaint(painter: _GenericHeroPainter()),
              ),
            ),
            SizedBox(
              height: size.height * 0.35,
              child: SafeArea(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 90, height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(
                              colors: [_kPrimaryMid, _kPrimary]),
                          border: Border.all(
                              color: _kAccent.withOpacity(0.5), width: 2),
                          boxShadow: [BoxShadow(
                              color: _kAccent.withOpacity(0.3),
                              blurRadius: 20)],
                        ),
                        child: const Icon(Icons.mosque_rounded,
                            color: _kAccent, size: 40),
                      ),
                      const SizedBox(height: 14),
                      const Text('دليلك',
                          style: TextStyle(fontFamily: 'Amiri', fontSize: 36,
                              color: Colors.white, fontWeight: FontWeight.bold,
                              shadows: [Shadow(
                                  color: Colors.black26, blurRadius: 8)])),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: _kAccent.withOpacity(0.3), width: 1),
                        ),
                        child: const Text('الإصدار 3.0.0',
                            style: TextStyle(color: Colors.white60,
                                fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ]),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const SizedBox(height: 8),

              _aboutCard(
                isDark: isDark,
                icon: Icons.info_outline_rounded,
                title: 'عن التطبيق',
                content:
                    'دليلك هو تطبيق إسلامي شامل يهدف إلى تسهيل الوصول '
                    'إلى القرآن الكريم والأذكار اليومية ومواقيت الصلاة '
                    'واتجاه القبلة وكثير من الميزات الإسلامية.',
              ),

              const SizedBox(height: 14),

              _aboutCard(
                isDark: isDark,
                icon: Icons.mosque_rounded,
                title: 'رسالتنا',
                content:
                    'نسعى إلى تقديم تجربة روحية متكاملة تُعين المسلم '
                    'على ذكر الله والتقرب إليه في كل وقت وحين.',
              ),

              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                    blurRadius: 14, offset: const Offset(0, 4))],
                ),
                child: const Center(
                  child: Text(
                    'نسأل الله أن ينفع بهذا العمل',
                    style: TextStyle(fontFamily: 'Amiri', fontSize: 20,
                        color: _kPrimary, fontWeight: FontWeight.bold,
                        height: 1.8),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

              const SizedBox(height: 36),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _aboutCard({required bool isDark, required IconData icon,
      required String title, required String content}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
          blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _kPrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _kPrimary, size: 18),
          ),
          const SizedBox(width: 12),
          Text(title, style: TextStyle(fontWeight: FontWeight.w800,
              fontSize: 15,
              color: isDark ? Colors.white : const Color(0xFF1a1a1a))),
        ]),
        const SizedBox(height: 12),
        Text(content, style: TextStyle(fontSize: 14, height: 1.8,
            color: isDark ? Colors.grey[300] : Colors.grey[700])),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════
//  ContactScreen
// ═══════════════════════════════════════════════
class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});
  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _nameCtrl    = TextEditingController();
  final _messageCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
      extendBodyBehindAppBar: true,
      drawer: const AppDrawer(),
      bottomNavigationBar: const BottomNavBar(currentIndex: -1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Builder(builder: (ctx) => IconButton(
          icon: Container(width: 36, height: 36,
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.menu_rounded, color: Colors.white, size: 19)),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        )),
        title: const Text('اتصل بنا',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
                fontWeight: FontWeight.bold, color: Colors.white,
                shadows: [Shadow(color: Colors.black26, blurRadius: 8)])),
        centerTitle: true,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(children: [
          // hero
          Stack(children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
              child: Container(
                width: double.infinity,
                height: size.height * 0.22,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF0a2218), _kPrimary]
                        : [_kPrimary, _kPrimaryMid],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                ),
                child: CustomPaint(painter: _GenericHeroPainter()),
              ),
            ),
            SizedBox(
              height: size.height * 0.22,
              child: SafeArea(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: _kAccent.withOpacity(0.35), width: 1),
                        ),
                        child: const Icon(Icons.email_rounded,
                            color: _kAccentL, size: 28),
                      ),
                      const SizedBox(height: 10),
                      const Text('aalhalabi517@gmail.com',
                          style: TextStyle(color: _kAccentL, fontSize: 14,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
          ]),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const SizedBox(height: 8),

              // form card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                    blurRadius: 14, offset: const Offset(0, 4))],
                ),
                child: Column(children: [
                  // name field
                  _field(
                    controller: _nameCtrl,
                    label: 'الاسم',
                    hint: 'أدخل اسمك',
                    icon: Icons.person_rounded,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),
                  // message field
                  _field(
                    controller: _messageCtrl,
                    label: 'الرسالة',
                    hint: 'اكتب رسالتك هنا',
                    icon: Icons.message_rounded,
                    isDark: isDark,
                    maxLines: 5,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (_nameCtrl.text.isNotEmpty &&
                            _messageCtrl.text.isNotEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: const Row(children: [
                              Icon(Icons.check_circle_rounded,
                                  color: Colors.white, size: 16),
                              SizedBox(width: 8),
                              Text('شكراً لك! سنتواصل معك قريباً'),
                            ]),
                            backgroundColor: _kPrimary,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            margin:
                                const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          ));
                          _nameCtrl.clear();
                          _messageCtrl.clear();
                        }
                      },
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('إرسال',
                          style: TextStyle(fontSize: 16,
                              fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kPrimary,
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                    ),
                  ),
                ]),
              ),

              const SizedBox(height: 36),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _field({required TextEditingController controller,
      required String label, required String hint, required IconData icon,
      required bool isDark, int maxLines = 1}) {
    return TextField(
      controller: controller,
      textAlign: TextAlign.right,
      maxLines: maxLines,
      style: TextStyle(
          color: isDark ? Colors.white : Colors.black87, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(
            color: isDark ? Colors.grey[600] : Colors.grey[400],
            fontSize: 13),
        labelStyle: TextStyle(
            color: isDark ? Colors.grey[400] : Colors.grey[600],
            fontSize: 13),
        filled: true,
        fillColor: isDark
            ? Colors.white.withOpacity(0.04)
            : Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
              color: isDark ? Colors.grey[800]! : Colors.grey[200]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
              color: isDark ? Colors.grey[800]! : Colors.grey[200]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _kPrimary, width: 1.5),
        ),
        prefixIcon: Icon(icon, color: _kAccent, size: 18),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Shared painter
// ─────────────────────────────────────────────
class _GenericHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(Offset(size.width, size.height), i * 60.0, p);
    }
    final rng = Random(33);
    final dp  = Paint()..color = Colors.white.withOpacity(0.06);
    for (int i = 0; i < 15; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 1.5 + 0.4, dp);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
