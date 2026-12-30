import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFC5A059);
const _kAccentL    = Color(0xFFE8C87A);

class QuranTrackerScreen extends StatefulWidget {
  const QuranTrackerScreen({super.key});
  @override
  State<QuranTrackerScreen> createState() => _QuranTrackerScreenState();
}

class _QuranTrackerScreenState extends State<QuranTrackerScreen>
    with SingleTickerProviderStateMixin {

  List<bool> _juzCompleted = List.filled(30, false);
  int    _totalKhatmat = 0;
  String _startDate    = '';
  int    _dailyGoal    = 1;

  late AnimationController _progressCtrl;
  late Animation<double>   _progressAnim;
  double _animatedProgress = 0;

  static const _key        = 'quran_tracker';
  static const _khatmatKey = 'quran_khatmat';
  static const _startKey   = 'quran_start_date';
  static const _goalKey    = 'quran_daily_goal';

  @override
  void initState() {
    super.initState();
    _progressCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 800));
    _progressAnim = CurvedAnimation(parent: _progressCtrl,
        curve: Curves.easeOutCubic);
    _load();
  }

  @override
  void dispose() { _progressCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getString(_key);
    List<bool> loaded = List.filled(30, false);
    if (raw != null) {
      final l = List<bool>.from(jsonDecode(raw) as List);
      if (l.length == 30) loaded = l;
    }
    setState(() {
      _juzCompleted = loaded;
      _totalKhatmat = prefs.getInt(_khatmatKey) ?? 0;
      _startDate    = prefs.getString(_startKey) ?? '';
      _dailyGoal    = prefs.getInt(_goalKey) ?? 1;
    });
    _animateProgress(_completedCount / 30);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_juzCompleted));
    await prefs.setInt(_khatmatKey, _totalKhatmat);
    await prefs.setString(_startKey, _startDate);
    await prefs.setInt(_goalKey, _dailyGoal);
  }

  void _animateProgress(double target) {
    _progressAnim = Tween(begin: _animatedProgress, end: target)
        .animate(CurvedAnimation(parent: _progressCtrl,
            curve: Curves.easeOutCubic));
    _progressCtrl
      ..reset()
      ..forward();
    _animatedProgress = target;
  }

  int    get _completedCount => _juzCompleted.where((v) => v).length;
  double get _progress       => _completedCount / 30;

  void _toggleJuz(int idx) {
    HapticFeedback.selectionClick();
    setState(() => _juzCompleted[idx] = !_juzCompleted[idx]);
    _animateProgress(_completedCount / 30);
    _save();
    if (_juzCompleted.every((v) => v)) _showKhatmaDialog();
  }

  void _resetProgress() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('إعادة تعيين'),
        content: const Text('هل تريد بدء ختمة جديدة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: Text('إلغاء',
                  style: TextStyle(color: Colors.grey[600]))),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _juzCompleted = List.filled(30, false);
                _startDate    = _todayStr();
              });
              _animateProgress(0);
              _save();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: const Text('بدء جديد'),
          ),
        ],
      ),
    );
  }

  void _showKhatmaDialog() {
    setState(() => _totalKhatmat++);
    _save();
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_kPrimary, _kPrimaryMid],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: _kPrimary.withOpacity(0.5),
                blurRadius: 24)],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🎉', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 16),
            const Text('مبارك! أكملت ختمة القرآن',
                style: TextStyle(fontFamily: 'Amiri', fontSize: 22,
                    color: Colors.white, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text('مجموع الختمات: $_totalKhatmat',
                style: const TextStyle(color: _kAccentL,
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () { Navigator.pop(context); _resetProgress(); },
              style: ElevatedButton.styleFrom(backgroundColor: _kAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 12)),
              child: const Text('بدء ختمة جديدة'),
            ),
          ]),
        ),
      ),
    );
  }

  String _todayStr() {
    final n = DateTime.now();
    return '${n.day}/${n.month}/${n.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;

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
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Hero ──
            SliverToBoxAdapter(child: _buildHero(isDark, size)),

            // ── Stats row ──
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverToBoxAdapter(child: _buildStatsRow(isDark)),
            ),

            // ── Daily goal ──
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              sliver: SliverToBoxAdapter(child: _buildGoalCard(isDark)),
            ),

            // ── Section label ──
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
              sliver: SliverToBoxAdapter(child: _sectionLabel('الأجزاء الثلاثون', isDark)),
            ),

            // ── Juz grid ──
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _JuzTile(
                    index:     i,
                    done:      _juzCompleted[i],
                    isDark:    isDark,
                    onTap:     () => _toggleJuz(i),
                  ),
                  childCount: 30,
                ),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 17),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text('تتبع الختمات',
          style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
              fontWeight: FontWeight.bold, color: Colors.white,
              shadows: [Shadow(color: Colors.black26, blurRadius: 8)])),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton(
            icon: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.refresh_rounded,
                  color: Colors.white, size: 19),
            ),
            onPressed: _resetProgress,
          ),
        ),
      ],
    );
  }

  Widget _buildHero(bool isDark, Size size) {
    return Stack(children: [
      ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(44),
          bottomRight: Radius.circular(44),
        ),
        child: Container(
          width: double.infinity,
          height: size.height * 0.3,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF0a2218), _kPrimary]
                  : [_kPrimary, _kPrimaryMid],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
          ),
          child: CustomPaint(painter: _TrackerBgPainter()),
        ),
      ),
      SizedBox(
        height: size.height * 0.3,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // progress ring
                AnimatedBuilder(
                  animation: _progressAnim,
                  builder: (_, __) => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 110, height: 110,
                        child: Stack(alignment: Alignment.center, children: [
                          SizedBox(
                            width: 110, height: 110,
                            child: CustomPaint(
                              painter: _ProgressRingPainter(
                                  _progressAnim.value),
                            ),
                          ),
                          Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(
                              '${(_progressAnim.value * 100).toInt()}%',
                              style: const TextStyle(color: Colors.white,
                                  fontSize: 26, fontWeight: FontWeight.w900,
                                  fontFamily: 'Cairo'),
                            ),
                            Text('$_completedCount/30',
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 12)),
                          ]),
                        ]),
                      ),
                      const SizedBox(width: 24),
                      Column(crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('$_completedCount جزءاً مكتملاً',
                            style: const TextStyle(color: Colors.white,
                                fontSize: 17, fontWeight: FontWeight.w800,
                                fontFamily: 'Cairo')),
                        const SizedBox(height: 4),
                        Text('الختمات: $_totalKhatmat',
                            style: const TextStyle(color: _kAccentL,
                                fontSize: 13, fontWeight: FontWeight.w700)),
                        if (_startDate.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text('بدأت: $_startDate',
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 11)),
                        ],
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _buildStatsRow(bool isDark) {
    final remaining  = 30 - _completedCount;
    final daysNeeded = _dailyGoal > 0 ? (remaining / _dailyGoal).ceil() : 0;
    return Row(children: [
      _statCard('$_completedCount', 'مكتمل', Colors.green, isDark),
      const SizedBox(width: 10),
      _statCard('$remaining', 'متبقي', Colors.orange, isDark),
      const SizedBox(width: 10),
      _statCard('$daysNeeded', 'يوم متوقع', _kPrimary, isDark),
    ]);
  }

  Widget _statCard(String val, String lbl, Color c, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Column(children: [
          Text(val, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900,
              color: c, fontFamily: 'Cairo')),
          const SizedBox(height: 2),
          Text(lbl, style: TextStyle(fontSize: 10,
              color: isDark ? Colors.grey[500] : Colors.grey[500])),
        ]),
      ),
    );
  }

  Widget _buildGoalCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
          blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _kAccent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.track_changes_rounded,
              color: _kAccent, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text('هدفي اليومي',
            style: TextStyle(fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF1a1a1a)))),
        // minus
        GestureDetector(
          onTap: _dailyGoal > 1
              ? () { setState(() => _dailyGoal--); _save(); }
              : null,
          child: Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: _kPrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.remove_rounded,
                color: _dailyGoal > 1 ? _kPrimary : Colors.grey, size: 18),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: _kPrimary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('$_dailyGoal جزء',
              style: const TextStyle(color: Colors.white,
                  fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
        ),
        // plus
        GestureDetector(
          onTap: _dailyGoal < 5
              ? () { setState(() => _dailyGoal++); _save(); }
              : null,
          child: Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: _kPrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.add_rounded,
                color: _dailyGoal < 5 ? _kPrimary : Colors.grey, size: 18),
          ),
        ),
      ]),
    );
  }

  Widget _sectionLabel(String text, bool isDark) {
    return Row(children: [
      Container(
        width: 4, height: 18,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_kAccent, _kAccentL],
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 10),
      Text(text, style: TextStyle(
          fontSize: 15, fontWeight: FontWeight.w800,
          color: isDark ? Colors.white : const Color(0xFF1a1a1a))),
    ]);
  }
}

// ─────────────────────────────────────────────
//  Juz tile
// ─────────────────────────────────────────────
class _JuzTile extends StatelessWidget {
  final int idx;
  final bool done;
  final bool isDark;
  final VoidCallback onTap;

  const _JuzTile({required int index, required this.done,
      required this.isDark, required this.onTap})
      : idx = index;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          gradient: done
              ? const LinearGradient(
                  colors: [_kPrimary, _kPrimaryMid],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)
              : null,
          color: done ? null
              : (isDark ? const Color(0xFF1A1A1A) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: done ? null : Border.all(
            color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
            width: 1),
          boxShadow: done ? [BoxShadow(
            color: _kPrimary.withOpacity(0.3),
            blurRadius: 8, offset: const Offset(0, 3))] : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            done
                ? const Icon(Icons.check_rounded, color: _kAccentL, size: 18)
                : Text('${idx + 1}',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800,
                        fontFamily: 'Cairo',
                        color: isDark ? Colors.grey[400] : Colors.grey[600])),
            const SizedBox(height: 2),
            Text(done ? '${idx + 1}' : 'ج',
                style: TextStyle(fontSize: 9,
                    color: done ? Colors.white60
                        : (isDark ? Colors.grey[600] : Colors.grey[400]))),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════
//  Painters
// ═════════════════════════════════════════════
class _ProgressRingPainter extends CustomPainter {
  final double progress;
  _ProgressRingPainter(this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r      = size.width / 2 - 7;

    canvas.drawCircle(center, r,
        Paint()
          ..color = Colors.white.withOpacity(0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8);

    if (progress <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -pi / 2, 2 * pi * progress, false,
      Paint()
        ..shader = SweepGradient(
          startAngle: -pi / 2,
          endAngle: -pi / 2 + 2 * pi * progress,
          colors: const [_kAccent, _kAccentL, _kAccent],
        ).createShader(Rect.fromCircle(center: center, radius: r))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
  }
  @override
  bool shouldRepaint(_ProgressRingPainter old) => old.progress != progress;
}

class _TrackerBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(Offset(0, 0), i * 65.0, p);
    }
    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(
          Offset(size.width, size.height), i * 70.0, p);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
