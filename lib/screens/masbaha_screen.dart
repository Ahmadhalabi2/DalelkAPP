import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/azkar_api.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

class MasbahaScreen extends StatefulWidget {
  const MasbahaScreen({super.key});

  @override
  State<MasbahaScreen> createState() => _MasbahaScreenState();
}

class _MasbahaScreenState extends State<MasbahaScreen>
    with WidgetsBindingObserver {
  int count = 0;
  int target = 33;
  int totalCount = 0;
  List<Zikr> tasbihList = [];
  Zikr? selectedZikr;
  bool showZikrList = false;

  static const _countKey = 'masbaha_count';
  static const _totalKey = 'masbaha_total';
  static const _targetKey = 'masbaha_target';
  static const _zikrKey = 'masbaha_zikr_index';

  final List<int> quickTargets = [33, 99, 100, 1000];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadTasbih();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_countKey, count);
    await prefs.setInt(_totalKey, totalCount);
    await prefs.setInt(_targetKey, target);
    final idx = tasbihList.indexWhere((z) => z.text == selectedZikr?.text);
    await prefs.setInt(_zikrKey, idx >= 0 ? idx : 0);

    // ===== إحصائيات يومية =====
    final today = DateTime.now();
    final dayKey = 'tasbih_${today.year}_${today.month}_${today.day}';
    await prefs.setInt(dayKey, totalCount);

    // الأسبوع الحالي
    final weekKeys = List.generate(7, (i) {
      final d = today.subtract(Duration(days: i));
      return 'tasbih_${d.year}_${d.month}_${d.day}';
    });
    final weekData = weekKeys.map((k) => prefs.getInt(k) ?? 0).toList();
    await prefs.setString('tasbih_week', weekData.join(','));
  }

  Future<void> _loadState(List<Zikr> list) async {
    final prefs = await SharedPreferences.getInstance();
    final savedCount = prefs.getInt(_countKey) ?? 0;
    final savedTotal = prefs.getInt(_totalKey) ?? 0;
    final savedTarget = prefs.getInt(_targetKey) ?? 33;
    final savedIdx = prefs.getInt(_zikrKey) ?? 0;
    if (mounted) {
      setState(() {
        count = savedCount;
        totalCount = savedTotal;
        target = savedTarget;
        selectedZikr = list.isNotEmpty
            ? list[savedIdx.clamp(0, list.length - 1)]
            : null;
      });
    }
  }

  Future<void> loadTasbih() async {
    final tasbih = await AzkarApi.getTasbih();
    setState(() => tasbihList = tasbih);
    await _loadState(tasbih);
  }

  void increment() {
    HapticFeedback.lightImpact();
    setState(() {
      if (count < target) {
        count++;
        totalCount++;
        _saveState();
      } else {
        count = 0;
        HapticFeedback.mediumImpact();
        _saveState();
        // إشعار بصري عند الإكمال
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('أحسنت! اكتملت الدورة'),
              ],
            ),
            backgroundColor: const Color(0xFF1b4332),
            duration: const Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    });
  }

  void resetAll() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة تعيين', textDirection: TextDirection.rtl),
        content: const Text('هل تريد إعادة تعيين العدادات؟',
            textDirection: TextDirection.rtl),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('لا')),
          TextButton(
            onPressed: () {
              setState(() {
                count = 0;
                totalCount = 0;
              });
              _saveState();
              Navigator.pop(ctx);
            },
            child: const Text('نعم',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = target > 0 ? (count / target).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF121212) : const Color(0xFFF9F7F2),
      appBar: AppBar(
        title: const Text('المسبحة الإلكترونية',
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
        actions: [
          IconButton(
            icon: const Icon(FontAwesomeIcons.rotateLeft, size: 18),
            onPressed: resetAll,
            tooltip: 'إعادة تعيين',
          ),
        ],
      ),
      drawer: const AppDrawer(),
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
    // ===== إحصائيات الأسبوع =====
            _buildWeeklyStats(isDark),
            const SizedBox(height: 16),

            // ===== زر اختيار التسبيح =====
            ElevatedButton.icon(
              onPressed: () =>
                  setState(() => showZikrList = !showZikrList),
              icon: Icon(
                  showZikrList ? Icons.expand_less : FontAwesomeIcons.hand,
                  size: 18),
              label: Text(showZikrList ? 'إخفاء القائمة' : 'اختيار التسبيح'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1b4332),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25)),
              ),
            ),

            // ===== قائمة التسابيح =====
            if (showZikrList) ...[
              const SizedBox(height: 16),
              ...tasbihList.map((zikr) => Card(
                    color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      title: Text(zikr.text,
                          style: TextStyle(
                              fontFamily: 'Amiri',
                              color: isDark ? Colors.white : null),
                          textDirection: TextDirection.rtl),
                      subtitle: Text('(${zikr.count} مرة)'),
                      selected: selectedZikr?.text == zikr.text,
                      selectedTileColor:
                          const Color(0xFFC5A059).withOpacity(0.1),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      onTap: () {
                        setState(() {
                          selectedZikr = zikr;
                          target = zikr.count;
                          count = 0;
                          showZikrList = false;
                        });
                        _saveState();
                      },
                    ),
                  )),
            ],

            const SizedBox(height: 16),

            // ===== نص الذكر المختار =====
            if (selectedZikr != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 15)
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      selectedZikr!.text,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 22,
                        height: 1.9,
                        color: isDark ? Colors.white : const Color(0xFF1a1a1a),
                      ),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                    ),
                    if (selectedZikr!.benefit != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '• ${selectedZikr!.benefit}',
                        style: const TextStyle(
                            color: Color(0xFFC5A059), fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // ===== مجموع التسبيح =====
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('مجموع التسبيح',
                      style: TextStyle(
                          fontSize: 15,
                          color: isDark ? Colors.grey[300] : Colors.black87)),
                  Text(
                    '$totalCount',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1b4332),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ===== الزر الرئيسي =====
            GestureDetector(
              onTap: increment,
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1b4332), Color(0xFF2d6a4f)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1b4332).withOpacity(0.35),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$count',
                      style: const TextStyle(
                          fontSize: 68,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                    Text(
                      'من $target',
                      style: const TextStyle(
                          fontSize: 16, color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    const Icon(FontAwesomeIcons.hand,
                        color: Colors.white54, size: 18),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ===== شريط التقدم =====
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('$count / $target',
                        style: TextStyle(
                            color: isDark
                                ? Colors.grey[300]
                                : Colors.grey[700])),
                    Text('${(progress * 100).toInt()}%',
                        style: const TextStyle(
                            color: Color(0xFF1b4332),
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: isDark
                        ? Colors.grey[800]
                        : Colors.grey[200],
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF1b4332)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // ===== اختيار الهدف السريع =====
            Text('اختر الهدف:',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.grey[300] : Colors.black87)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: quickTargets.map((num) {
                final isActive = target == num;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      target = num;
                      count = 0;
                    });
                    _saveState();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 11),
                    decoration: BoxDecoration(
                      gradient: isActive
                          ? const LinearGradient(
                              colors: [Color(0xFF1b4332), Color(0xFF2d6a4f)])
                          : null,
                      color: isActive
                          ? null
                          : isDark
                              ? Colors.grey[800]
                              : Colors.grey[200],
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Text(
                      '$num',
                      style: TextStyle(
                        color: isActive
                            ? Colors.white
                            : isDark
                                ? Colors.grey[300]
                                : Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyStats(bool isDark) {
    return FutureBuilder<List<int>>(
      future: _loadWeekData(),
      builder: (context, snap) {
        final data   = snap.data ?? List.filled(7, 0);
        final maxVal = data.isEmpty ? 1 : data.reduce((a, b) => a > b ? a : b);
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(
                color: Colors.black.withOpacity(0.05), blurRadius: 10)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('تسبيح آخر 7 أيام',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14,
                      color: isDark ? Colors.white : const Color(0xFF1b4332))),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (i) {
                  final val    = data[i];
                  final height = maxVal > 0
                      ? (val / maxVal * 55).clamp(4.0, 55.0)
                      : 4.0;
                  final isToday = i == 6;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (val > 0)
                        Text('$val',
                            style: TextStyle(
                                fontSize: 9,
                                color: isDark ? Colors.grey[400] : Colors.grey[600])),
                      const SizedBox(height: 3),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        width: 24, height: height,
                        decoration: BoxDecoration(
                          color: isToday
                              ? const Color(0xFFC5A059)
                              : const Color(0xFF1b4332).withOpacity(
                                  isDark ? 0.6 : 0.4),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(isToday ? 'اليوم' : '${7 - i - 1}',
                          style: TextStyle(
                              fontSize: 9,
                              color: isToday
                                  ? const Color(0xFFC5A059)
                                  : (isDark ? Colors.grey[500] : Colors.grey[500]))),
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
