import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
//  Screen
// ─────────────────────────────────────────────
class MasbahaScreen extends StatefulWidget {
  const MasbahaScreen({super.key});
  @override
  State<MasbahaScreen> createState() => _MasbahaScreenState();
}

class _MasbahaScreenState extends State<MasbahaScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {

  // ── State ──────────────────────────────────
  int count      = 0;
  int target     = 33;
  int totalCount = 0;
  List<Zikr> tasbihList = [];
  Zikr? selectedZikr;

  // ── Animation controllers ───────────────────
  late AnimationController _tapCtrl;      // button scale on tap
  late AnimationController _ringCtrl;     // progress ring pulse
  late AnimationController _completeCtrl; // completion burst
  late Animation<double>   _tapScale;
  late Animation<double>   _ringPulse;
  late Animation<double>   _completeBurst;

  // ── SharedPreferences keys ──────────────────
  static const _countKey  = 'masbaha_count';
  static const _totalKey  = 'masbaha_total';
  static const _targetKey = 'masbaha_target';
  static const _zikrKey   = 'masbaha_zikr_index';

  final List<int> _quickTargets = [33, 99, 100, 1000];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // tap scale
    _tapCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _tapScale = Tween(begin: 1.0, end: 0.93).animate(
        CurvedAnimation(parent: _tapCtrl, curve: Curves.easeOut));

    // ring pulse (idle breathing)
    _ringCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat(reverse: true);
    _ringPulse = Tween(begin: 0.97, end: 1.03).animate(
        CurvedAnimation(parent: _ringCtrl, curve: Curves.easeInOut));

    // completion burst
    _completeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _completeBurst = CurvedAnimation(
            parent: _completeCtrl, curve: Curves.easeOut)
        .drive(Tween(begin: 0.0, end: 1.0));

    loadTasbih();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tapCtrl.dispose();
    _ringCtrl.dispose();
    _completeCtrl.dispose();
    _saveState();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _saveState();
    }
  }

  // ─────────────────────────────────────────────
  //  Persistence
  // ─────────────────────────────────────────────
  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_countKey,  count);
    await prefs.setInt(_totalKey,  totalCount);
    await prefs.setInt(_targetKey, target);
    final idx = tasbihList.indexWhere((z) => z.text == selectedZikr?.text);
    await prefs.setInt(_zikrKey, idx >= 0 ? idx : 0);

    // daily stats
    final today  = DateTime.now();
    final dayKey = 'tasbih_${today.year}_${today.month}_${today.day}';
    await prefs.setInt(dayKey, totalCount);
  }

  Future<void> _loadState(List<Zikr> list) async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        count      = prefs.getInt(_countKey)  ?? 0;
        totalCount = prefs.getInt(_totalKey)  ?? 0;
        target     = prefs.getInt(_targetKey) ?? 33;
        final idx  = (prefs.getInt(_zikrKey) ?? 0)
            .clamp(0, list.isEmpty ? 0 : list.length - 1);
        selectedZikr = list.isNotEmpty ? list[idx] : null;
      });
    }
  }

  Future<void> loadTasbih() async {
    final tasbih = await AzkarApi.getTasbih();
    setState(() => tasbihList = tasbih);
    await _loadState(tasbih);
  }

  // ─────────────────────────────────────────────
  //  Actions
  // ─────────────────────────────────────────────
  Future<void> _increment() async {
    HapticFeedback.lightImpact();

    // tap animation
    await _tapCtrl.forward();
    _tapCtrl.reverse();

    setState(() {
      if (count < target) {
        count++;
        totalCount++;
        _saveState();
      } else {
        // completed a round
        count = 0;
        HapticFeedback.mediumImpact();
        _saveState();
        _completeCtrl
          ..reset()
          ..forward();
        _showCompletionSnack();
      }
    });
  }

  void _showCompletionSnack() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('أحسنت! اكتملت الدورة ✨',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        backgroundColor: _kPrimary,
        duration: const Duration(milliseconds: 1600),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      ),
    );
  }

  void _resetAll() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          textDirection: TextDirection.rtl,
          children: [
            Icon(Icons.refresh_rounded, color: _kPrimary),
            SizedBox(width: 10),
            Text('إعادة تعيين'),
          ],
        ),
        content: const Text('هل تريد إعادة تعيين العدادات؟',
            textDirection: TextDirection.rtl),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء',
                  style: TextStyle(color: Colors.grey[600]))),
          ElevatedButton(
            onPressed: () {
              setState(() { count = 0; totalCount = 0; });
              _saveState();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[700],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('إعادة تعيين'),
          ),
        ],
      ),
    );
  }

  void _showZikrSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ZikrBottomSheet(
        tasbihList: tasbihList,
        selectedZikr: selectedZikr,
        onSelect: (zikr) {
          setState(() {
            selectedZikr = zikr;
            target = zikr.count;
            count  = 0;
          });
          _saveState();
          Navigator.pop(ctx);
        },
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    final progress = target > 0 ? (count / target).clamp(0.0, 1.0) : 0.0;
    final size     = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(isDark),
      drawer: const AppDrawer(),
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Hero header ──
          SliverToBoxAdapter(child: _buildHero(isDark, size, progress)),

          // ── Zikr text card ──
          if (selectedZikr != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _buildZikrCard(isDark),
              ),
            ),

          // ── Stats row ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverToBoxAdapter(
              child: _buildStatsRow(isDark),
            ),
          ),

          // ── Quick targets ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverToBoxAdapter(
              child: _buildQuickTargets(isDark),
            ),
          ),

          // ── Weekly chart ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
            sliver: SliverToBoxAdapter(
              child: _buildWeeklyChart(isDark),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  AppBar
  // ─────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.menu_rounded,
                color: Colors.white, size: 20),
          ),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: const Text(
        'المسبحة',
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          shadows: [Shadow(color: Colors.black26, blurRadius: 8)],
        ),
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton(
            icon: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(FontAwesomeIcons.rotateLeft,
                  color: Colors.white, size: 17),
            ),
            onPressed: _resetAll,
          ),
        ),
      ],
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Hero  (gradient + big tap button)
  // ─────────────────────────────────────────────
  Widget _buildHero(bool isDark, Size size, double progress) {
    return Stack(
      children: [
        // gradient bg
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft:  Radius.circular(48),
            bottomRight: Radius.circular(48),
          ),
          child: Container(
            width:  double.infinity,
            height: size.height * 0.52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF0a2218), _kPrimary, const Color(0xFF0a2218)]
                    : [_kPrimary, _kPrimaryMid, _kPrimary],
                begin: Alignment.topLeft,
                end:   Alignment.bottomRight,
              ),
            ),
            child: CustomPaint(painter: _HeroBgPainter()),
          ),
        ),

        // content
        SizedBox(
          height: size.height * 0.52,
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 8),

                // zikr selector button
                GestureDetector(
                  onTap: _showZikrSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 9),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: _kAccent.withOpacity(0.35), width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.tune_rounded,
                            color: _kAccentL, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          selectedZikr != null
                              ? _truncate(selectedZikr!.text, 28)
                              : 'اختر التسبيح',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.expand_more_rounded,
                            color: Colors.white54, size: 18),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // circular progress + tap button
                _buildTapButton(progress),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _truncate(String text, int max) =>
      text.length > max ? '${text.substring(0, max)}…' : text;

  Widget _buildTapButton(double progress) {
    return AnimatedBuilder(
      animation: Listenable.merge([_tapScale, _ringPulse, _completeBurst]),
      builder: (_, __) {
        final burst = _completeBurst.value;
        return GestureDetector(
          onTap: _increment,
          child: Transform.scale(
            scale: _tapScale.value,
            child: SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // ── completion burst rings ──
                  if (burst > 0) ...[
                    for (int i = 0; i < 3; i++)
                      Opacity(
                        opacity: ((1.0 - burst) * (1.0 - i * 0.3))
                            .clamp(0.0, 1.0),
                        child: Container(
                          width:  220 + burst * (40 + i * 25),
                          height: 220 + burst * (40 + i * 25),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _kAccent
                                  .withOpacity(0.6 - i * 0.15),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],

                  // ── progress ring ──
                  Transform.scale(
                    scale: _ringPulse.value,
                    child: SizedBox(
                      width: 220,
                      height: 220,
                      child: CustomPaint(
                        painter: _ProgressRingPainter(progress),
                      ),
                    ),
                  ),

                  // ── inner button circle ──
                  Container(
                    width: 172,
                    height: 172,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [_kPrimaryMid, _kPrimary],
                        begin: Alignment.topLeft,
                        end:   Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _kPrimary.withOpacity(0.5),
                          blurRadius: 30,
                          spreadRadius: 4,
                        ),
                        BoxShadow(
                          color: _kAccent.withOpacity(0.1),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // count number
                        Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 62,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1,
                            fontFamily: 'Cairo',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'من $target',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white54,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(FontAwesomeIcons.handPointUp,
                                  color: _kAccentL, size: 11),
                              const SizedBox(width: 5),
                              const Text(
                                'اضغط',
                                style: TextStyle(
                                  color: _kAccentL,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────
  //  Zikr card
  // ─────────────────────────────────────────────
  Widget _buildZikrCard(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _kAccent.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _kPrimary.withOpacity(isDark ? 0.15 : 0.07),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // header
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 24, height: 1.5,
                  color: _kAccent.withOpacity(0.4),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.auto_awesome, color: _kAccent, size: 14),
                const SizedBox(width: 8),
                Text(
                  'التسبيح المختار',
                  style: TextStyle(
                    color: _kAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 24, height: 1.5,
                  color: _kAccent.withOpacity(0.4),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Text(
              selectedZikr!.text,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 22,
                height: 2.0,
                color: isDark ? Colors.white : const Color(0xFF1a1a1a),
              ),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
            ),

            if (selectedZikr!.benefit != null &&
                selectedZikr!.benefit!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: _kAccent.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  selectedZikr!.benefit!,
                  style: const TextStyle(
                    color: _kAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Stats row
  // ─────────────────────────────────────────────
  Widget _buildStatsRow(bool isDark) {
    final progress = target > 0 ? (count / target).clamp(0.0, 1.0) : 0.0;

    return Row(
      children: [
        _statCard(
          isDark,
          icon: FontAwesomeIcons.infinity,
          label: 'الإجمالي',
          value: '$totalCount',
          accent: _kPrimary,
        ),
        const SizedBox(width: 12),
        _statCard(
          isDark,
          icon: FontAwesomeIcons.bullseye,
          label: 'الهدف',
          value: '$target',
          accent: const Color(0xFF0d3b6e),
        ),
        const SizedBox(width: 12),
        _statCard(
          isDark,
          icon: FontAwesomeIcons.chartLine,
          label: 'المنجز',
          value: '${(progress * 100).toInt()}%',
          accent: const Color(0xFF4a1a6e),
        ),
      ],
    );
  }

  Widget _statCard(bool isDark,
      {required IconData icon,
      required String label,
      required String value,
      required Color accent}) {    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 16),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : const Color(0xFF1a1a1a),
                fontFamily: 'Cairo',
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Quick targets
  // ─────────────────────────────────────────────
  Widget _buildQuickTargets(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4, height: 18,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_kAccent, _kAccentL],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'الهدف السريع',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF1a1a1a),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: _quickTargets.map((num) {
            final isActive = target == num;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() { target = num; count = 0; });
                  _saveState();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: isActive
                        ? const LinearGradient(
                            colors: [_kPrimary, _kPrimaryMid],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isActive
                        ? null
                        : isDark
                            ? const Color(0xFF1A1A1A)
                            : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: isActive
                        ? null
                        : Border.all(
                            color: isDark
                                ? Colors.grey[800]!
                                : Colors.grey[200]!,
                            width: 1,
                          ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: _kPrimary.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            )
                          ]
                        : null,
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$num',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          color: isActive
                              ? Colors.white
                              : (isDark
                                  ? Colors.grey[300]
                                  : Colors.grey[700]),
                          fontFamily: 'Cairo',
                        ),
                      ),
                      if (isActive)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          width: 16, height: 2,
                          decoration: BoxDecoration(
                            color: _kAccent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  //  Weekly chart
  // ─────────────────────────────────────────────
  Widget _buildWeeklyChart(bool isDark) {
    return FutureBuilder<List<int>>(
      future: _loadWeekData(),
      builder: (context, snap) {
        final data   = snap.data ?? List.filled(7, 0);
        final maxVal = data.isEmpty
            ? 1
            : data.reduce((a, b) => a > b ? a : b).clamp(1, 999999);

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _kPrimary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(FontAwesomeIcons.chartBar,
                        color: _kPrimary, size: 14),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'تسبيح آخر 7 أيام',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: isDark
                          ? Colors.white
                          : const Color(0xFF1a1a1a),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _kAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'الإجمالي: $totalCount',
                      style: const TextStyle(
                        color: _kAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // bars
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (i) {
                  final val     = data[i];
                  final barH    = maxVal > 0
                      ? (val / maxVal * 72).clamp(4.0, 72.0)
                      : 4.0;
                  final isToday = i == 6;
                  final dayLabels = ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];
                  final today = DateTime.now();
                  final dayLabel = dayLabels[
                      today.subtract(Duration(days: 6 - i)).weekday % 7];

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // value label
                      Text(
                        val > 0 ? '$val' : '',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: isToday ? _kAccent : Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 4),

                      // bar
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutBack,
                        width: 26,
                        height: barH,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isToday
                                ? [_kAccentL, _kAccent]
                                : [
                                    _kPrimary.withOpacity(isDark ? 0.6 : 0.5),
                                    _kPrimary.withOpacity(isDark ? 0.3 : 0.25),
                                  ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: isToday
                              ? [
                                  BoxShadow(
                                    color: _kAccent.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                      ),

                      const SizedBox(height: 6),

                      // day label
                      Text(
                        isToday ? 'اليوم' : dayLabel,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: isToday
                              ? FontWeight.w800
                              : FontWeight.w400,
                          color: isToday ? _kAccent : Colors.grey[500],
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<List<int>> _loadWeekData() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now();
    return List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      return prefs.getInt('tasbih_${d.year}_${d.month}_${d.day}') ?? 0;
    });
  }
}

// ─────────────────────────────────────────────
//  Zikr Bottom Sheet
// ─────────────────────────────────────────────
class _ZikrBottomSheet extends StatelessWidget {
  final List<Zikr>  tasbihList;
  final Zikr?       selectedZikr;
  final void Function(Zikr) onSelect;

  const _ZikrBottomSheet({
    required this.tasbihList,
    required this.selectedZikr,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161616) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // handle
          Container(
            margin: const EdgeInsets.only(top: 14),
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // title
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Row(
              children: [
                const Icon(Icons.tune_rounded, color: _kAccent, size: 18),
                const SizedBox(width: 10),
                Text(
                  'اختر التسبيح',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF1a1a1a),
                  ),
                ),
              ],
            ),
          ),

          Divider(color: isDark ? Colors.grey[800] : Colors.grey[200]),

          // list
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.5,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: tasbihList.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (ctx, i) {
                final zikr     = tasbihList[i];
                final isActive = selectedZikr?.text == zikr.text;

                return GestureDetector(
                  onTap: () => onSelect(zikr),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isActive
                          ? _kPrimary.withOpacity(isDark ? 0.25 : 0.08)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      border: isActive
                          ? Border.all(
                              color: _kPrimary.withOpacity(0.3), width: 1)
                          : null,
                    ),
                    child: Row(
                      children: [
                        // active check / number
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 32, height: 32,
                          decoration: BoxDecoration(
                            color: isActive
                                ? _kPrimary
                                : _kPrimary.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: isActive
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 16)
                                : Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.grey[400]
                                          : _kPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(width: 14),

                        // zikr text
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                zikr.text,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 16,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF1a1a1a),
                                  height: 1.6,
                                ),
                                textDirection: TextDirection.rtl,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${zikr.count} مرة',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isActive ? _kAccent : Colors.grey[500],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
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
    );
  }
}

// ═════════════════════════════════════════════
//  PAINTERS
// ═════════════════════════════════════════════

/// Circular progress ring with gradient arc
class _ProgressRingPainter extends CustomPainter {
  final double progress;
  _ProgressRingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;

    // track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withOpacity(0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );

    if (progress <= 0) return;

    // progress arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: -pi / 2,
          endAngle:   -pi / 2 + 2 * pi * progress,
          colors: const [_kAccent, _kAccentL, _kAccent],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // glowing dot at tip of arc
    final tipAngle = -pi / 2 + 2 * pi * progress;
    final tipX     = center.dx + radius * cos(tipAngle);
    final tipY     = center.dy + radius * sin(tipAngle);

    canvas.drawCircle(
      Offset(tipX, tipY),
      7,
      Paint()
        ..color = _kAccentL.withOpacity(0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(
      Offset(tipX, tipY),
      4.5,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_ProgressRingPainter old) =>
      old.progress != progress;
}

/// Hero background geometric pattern
class _HeroBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // top-left arcs
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(Offset(0, 0), i * 65.0, paint);
    }

    // bottom-right arcs
    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(
          Offset(size.width, size.height), i * 75.0, paint);
    }

    // star dots
    final dotPaint = Paint()..color = Colors.white.withOpacity(0.07);
    final rng = Random(99);
    for (int i = 0; i < 25; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width,
            rng.nextDouble() * size.height),
        rng.nextDouble() * 1.8 + 0.4,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
