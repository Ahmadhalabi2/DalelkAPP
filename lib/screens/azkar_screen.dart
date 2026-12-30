import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../models/models.dart';
import '../services/azkar_api.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

// ─────────────────────────────────────────────
//  Constants
// ─────────────────────────────────────────────
const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFC5A059);
const _kAccentL    = Color(0xFFE8C87A);

// ─────────────────────────────────────────────
//  Tab metadata
// ─────────────────────────────────────────────
class _TabMeta {
  final String key;
  final String label;
  final IconData icon;
  final List<Color> colors;
  const _TabMeta(this.key, this.label, this.icon, this.colors);
}

const _tabs = [
  _TabMeta('morning',    'الصباح',    FontAwesomeIcons.sun,
      [Color(0xFF1b4332), Color(0xFF2d6a4f)]),
  _TabMeta('evening',    'المساء',    FontAwesomeIcons.moon,
      [Color(0xFF0d3b6e), Color(0xFF1565c0)]),
  _TabMeta('sleep',      'النوم',     FontAwesomeIcons.bed,
      [Color(0xFF4a1a6e), Color(0xFF7b1fa2)]),
  _TabMeta('tasbih',     'التسبيح',   FontAwesomeIcons.star,
      [Color(0xFF5d2906), Color(0xFFbf360c)]),
  _TabMeta('afterPrayer','بعد الصلاة',FontAwesomeIcons.handsPraying,
      [Color(0xFF006064), Color(0xFF00838f)]),
  _TabMeta('general',    'عامة',      FontAwesomeIcons.bookOpen,
      [Color(0xFF880e4f), Color(0xFFc2185b)]),
];

// ─────────────────────────────────────────────
//  Screen
// ─────────────────────────────────────────────
class AzkarScreen extends StatefulWidget {
  const AzkarScreen({super.key});
  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen>
    with SingleTickerProviderStateMixin {

  int    _activeIdx = 0;
  Map<String, List<Zikr>> _azkarData = {};
  bool   _isLoading = true;
  late AnimationController _tabAnimCtrl;
  late Animation<double>   _tabAnim;

  @override
  void initState() {
    super.initState();
    _tabAnimCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _tabAnim = CurvedAnimation(parent: _tabAnimCtrl, curve: Curves.easeOut);
    _loadAzkar();
  }

  @override
  void dispose() {
    _tabAnimCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAzkar() async {
    final data = await AzkarApi.getAzkar();
    setState(() { _azkarData = data; _isLoading = false; });
    _tabAnimCtrl.forward();
  }

  void _selectTab(int idx) {
    if (idx == _activeIdx) return;
    HapticFeedback.selectionClick();
    _tabAnimCtrl.reset();
    setState(() => _activeIdx = idx);
    _tabAnimCtrl.forward();
  }

  void _copyZikr(Zikr zikr) {
    final text = '${zikr.text}\n(${zikr.count} مرة)'
        '${zikr.reference != null ? '\n[${zikr.reference}]' : ''}';
    Clipboard.setData(ClipboardData(text: text));
    _showSnack('تم نسخ الذكر', _kPrimary, Icons.check_circle_rounded);
  }

  void _shareZikr(Zikr zikr) {
    final text = '${zikr.text}\n\n'
        '📿 العدد: ${zikr.count} مرة'
        '${zikr.reference != null ? '\n📚 المرجع: ${zikr.reference}' : ''}'
        '${zikr.benefit != null ? '\n✨ الفائدة: ${zikr.benefit}' : ''}'
        '\n\nمن تطبيق دليلك 🌙';
    Clipboard.setData(ClipboardData(text: text));
    _showSnack('تم نسخ الذكر للمشاركة', _kAccent, Icons.share_rounded);
  }

  void _showSnack(String msg, Color bg, IconData icon) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(icon, color: Colors.white, size: 17),
        const SizedBox(width: 8),
        Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      ]),
      backgroundColor: bg,
      duration: const Duration(milliseconds: 1600),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    ));
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;
    final meta   = _tabs[_activeIdx];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
        extendBodyBehindAppBar: true,
        appBar: _buildAppBar(isDark),
        drawer: const AppDrawer(),
        bottomNavigationBar: const BottomNavBar(currentIndex: 3),
        body: Column(children: [
          // ── Hero header ──
          _buildHero(isDark, size, meta),

          // ── Tab pills ──
          _buildTabRow(isDark),

          // ── Content ──
          Expanded(
            child: _isLoading
                ? _buildLoading(meta)
                : FadeTransition(
                    opacity: _tabAnim,
                    child: _buildZikrList(isDark, meta),
                  ),
          ),
        ]),
      ),
    );
  }

  // ─── AppBar ───────────────────────────────────
  PreferredSizeWidget _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: Builder(builder: (ctx) => IconButton(
        icon: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(Icons.menu_rounded, color: Colors.white, size: 19),
        ),
        onPressed: () => Scaffold.of(ctx).openDrawer(),
      )),
      title: const Text('الأذكار اليومية',
          style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
              fontWeight: FontWeight.bold, color: Colors.white,
              shadows: [Shadow(color: Colors.black26, blurRadius: 8)])),
      centerTitle: true,
    );
  }

  // ─── Hero ─────────────────────────────────────
  Widget _buildHero(bool isDark, Size size, _TabMeta meta) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      width: double.infinity,
      height: size.height * 0.22,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [meta.colors[0].withOpacity(0.85), meta.colors[1].withOpacity(0.7)]
              : [meta.colors[0], meta.colors[1]],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft:  Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: Stack(children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft:  Radius.circular(36),
              bottomRight: Radius.circular(36),
            ),
            child: CustomPaint(painter: _HeroBgPainter()),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // icon + label
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: _kAccent.withOpacity(0.35), width: 1),
                    ),
                    child: Icon(meta.icon, color: _kAccentL, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('أذكار ${meta.label}',
                        style: const TextStyle(color: Colors.white,
                            fontWeight: FontWeight.w800, fontSize: 20,
                            fontFamily: 'Amiri')),
                    const SizedBox(height: 2),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        key: ValueKey(_activeIdx),
                        '${_azkarData[meta.key]?.length ?? 0} ذكر',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 12),
                      ),
                    ),
                  ]),
                ]),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  // ─── Tab pills row ────────────────────────────
  Widget _buildTabRow(bool isDark) {
    return Container(
      height: 56,
      margin: const EdgeInsets.only(top: 14),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: _tabs.length,
        itemBuilder: (ctx, i) {
          final tab      = _tabs[i];
          final isActive = i == _activeIdx;

          return GestureDetector(
            onTap: () => _selectTab(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                gradient: isActive
                    ? LinearGradient(colors: tab.colors)
                    : null,
                color: isActive
                    ? null
                    : isDark ? const Color(0xFF1A1A1A) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: isActive
                    ? null
                    : Border.all(
                        color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                        width: 1),
                boxShadow: isActive
                    ? [BoxShadow(
                        color: tab.colors[0].withOpacity(0.35),
                        blurRadius: 10, offset: const Offset(0, 3))]
                    : null,
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(tab.icon,
                    size: 13,
                    color: isActive
                        ? Colors.white
                        : isDark ? Colors.grey[500]! : Colors.grey[500]!),
                const SizedBox(width: 7),
                Text(tab.label,
                    style: TextStyle(
                      color: isActive ? Colors.white
                          : isDark ? Colors.grey[400]! : Colors.grey[600]!,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 13,
                    )),
              ]),
            ),
          );
        },
      ),
    );
  }

  // ─── Loading ──────────────────────────────────
  Widget _buildLoading(_TabMeta meta) {
    return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 56, height: 56,
        decoration: BoxDecoration(
          color: meta.colors[0].withOpacity(0.1),
          shape: BoxShape.circle,
          border: Border.all(color: _kAccent.withOpacity(0.3), width: 1.5),
        ),
        child: Center(child: CircularProgressIndicator(
            color: meta.colors[0], strokeWidth: 2.5)),
      ),
      const SizedBox(height: 16),
      const Text('جاري تحميل الأذكار...',
          style: TextStyle(color: Colors.grey, fontSize: 14)),
    ]));
  }

  // ─── Zikr list ────────────────────────────────
  Widget _buildZikrList(bool isDark, _TabMeta meta) {
    final list = _azkarData[meta.key] ?? [];
    if (list.isEmpty) {
      return Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(meta.icon, size: 48, color: Colors.grey[400]),
        const SizedBox(height: 14),
        const Text('لا توجد أذكار في هذه الفئة',
            style: TextStyle(color: Colors.grey)),
      ]));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      physics: const BouncingScrollPhysics(),
      itemCount: list.length,
      itemBuilder: (ctx, i) => _ZikrCard(
        zikr:      list[i],
        index:     i,
        isDark:    isDark,
        accentColors: meta.colors,
        onCopy:    () => _copyZikr(list[i]),
        onShare:   () => _shareZikr(list[i]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Zikr Card
// ─────────────────────────────────────────────
class _ZikrCard extends StatelessWidget {
  final Zikr            zikr;
  final int             index;
  final bool            isDark;
  final List<Color>     accentColors;
  final VoidCallback    onCopy;
  final VoidCallback    onShare;

  const _ZikrCard({
    required this.zikr,
    required this.index,
    required this.isDark,
    required this.accentColors,
    required this.onCopy,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor   = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final accent      = accentColors[0];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.055),
            blurRadius: 16, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
        // top colored strip
        Container(
          height: 4,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: accentColors),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            // number badge
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: accent.withOpacity(0.25), width: 1),
                ),
                child: Text('${index + 1}',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Cairo',
                    )),
              ),
              // count badge
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Text('📿 ',
                      style: TextStyle(fontSize: 11)),
                  Text('${zikr.count} مرة',
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      )),
                ]),
              ),
            ]),

            const SizedBox(height: 14),

            // zikr text
            Text(
              zikr.text,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 21,
                height: 2.0,
                color: isDark ? Colors.white : const Color(0xFF1a1a1a),
              ),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
            ),

            // reference
            if (zikr.reference != null &&
                zikr.reference!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.grey[850]
                      : Colors.grey[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(mainAxisSize: MainAxisSize.min,
                    children: [
                  Icon(Icons.menu_book_rounded,
                      size: 13,
                      color: isDark ? Colors.grey[500] : Colors.grey[500]),
                  const SizedBox(width: 6),
                  Flexible(child: Text(zikr.reference!,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ))),
                ]),
              ),
            ],

            // benefit
            if (zikr.benefit != null &&
                zikr.benefit!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: _kAccent.withOpacity(isDark ? 0.08 : 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border(
                    right: BorderSide(color: _kAccent, width: 3.5)),
                ),
                child: Text(zikr.benefit!,
                    style: const TextStyle(
                      color: _kAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.6,
                    ),
                    textDirection: TextDirection.rtl),
              ),
            ],

            const SizedBox(height: 14),

            // action buttons
            Row(mainAxisAlignment: MainAxisAlignment.end,
                children: [
              _ActionBtn(
                icon: Icons.share_rounded,
                label: 'مشاركة',
                color: _kAccent,
                onTap: onShare,
                isDark: isDark,
              ),
              const SizedBox(width: 8),
              _ActionBtn(
                icon: Icons.copy_rounded,
                label: 'نسخ',
                color: accent,
                onTap: onCopy,
                isDark: isDark,
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final Color        color;
  final VoidCallback onTap;
  final bool         isDark;
  const _ActionBtn({required this.icon, required this.label,
      required this.color, required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: color.withOpacity(isDark ? 0.15 : 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.25), width: 1),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Painter
// ─────────────────────────────────────────────
class _HeroBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(Offset(size.width, 0), i * 60.0, paint);
    }
    final paint2 = Paint()
      ..color = Colors.white.withOpacity(0.03)
      ..strokeWidth = 1;
    final rng = Random(77);
    for (int i = 0; i < 20; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 1.5 + 0.4,
        paint2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
