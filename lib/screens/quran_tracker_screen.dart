import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

const _kPrimary = Color(0xFF1b4332);
const _kAccent  = Color(0xFFC5A059);

class QuranTrackerScreen extends StatefulWidget {
  const QuranTrackerScreen({super.key});
  @override
  State<QuranTrackerScreen> createState() => _QuranTrackerScreenState();
}

class _QuranTrackerScreenState extends State<QuranTrackerScreen> {
  // كل جزء: true = أُكمل
  List<bool> _juzCompleted = List.filled(30, false);
  int    _totalKhatmat  = 0;
  String _startDate     = '';
  String _targetDate    = '';
  int    _dailyGoalJuz  = 1;

  static const _key         = 'quran_tracker';
  static const _khatmatKey  = 'quran_khatmat';
  static const _startKey    = 'quran_start_date';
  static const _targetKey   = 'quran_target_date';
  static const _goalKey     = 'quran_daily_goal';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getString(_key);
    if (raw != null) {
      final list = List<bool>.from(jsonDecode(raw) as List);
      if (list.length == 30) setState(() => _juzCompleted = list);
    }
    setState(() {
      _totalKhatmat = prefs.getInt(_khatmatKey)  ?? 0;
      _startDate    = prefs.getString(_startKey)  ?? '';
      _targetDate   = prefs.getString(_targetKey) ?? '';
      _dailyGoalJuz = prefs.getInt(_goalKey)      ?? 1;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_juzCompleted));
    await prefs.setInt(_khatmatKey, _totalKhatmat);
    await prefs.setString(_startKey, _startDate);
    await prefs.setString(_targetKey, _targetDate);
    await prefs.setInt(_goalKey, _dailyGoalJuz);
  }

  int  get _completedCount => _juzCompleted.where((v) => v).length;
  double get _progress     => _completedCount / 30;

  void _toggleJuz(int idx) {
    setState(() => _juzCompleted[idx] = !_juzCompleted[idx]);
    _save();

    // إذا اكتملت الختمة
    if (_juzCompleted.every((v) => v)) {
      _showKhatmaDialog();
    }
  }

  void _resetProgress() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('إعادة تعيين'),
        content: const Text('هل تريد بدء ختمة جديدة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _juzCompleted = List.filled(30, false);
                _startDate = _todayStr();
              });
              _save();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: _kPrimary,
                foregroundColor: Colors.white),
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
            gradient: const LinearGradient(
                colors: [_kPrimary, Color(0xFF2d6a4f)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🎉', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 16),
            const Text('مبارك! أكملت ختمة القرآن الكريم',
                style: TextStyle(fontFamily: 'Amiri', fontSize: 22,
                    color: Colors.white, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text('مجموع الختمات: $_totalKhatmat',
                style: const TextStyle(color: _kAccent,
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _resetProgress();
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: _kAccent, foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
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
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('تتبع الختمات',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: _kPrimary,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded),
              onPressed: _resetProgress),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSummaryCard(isDark),
          const SizedBox(height: 16),
          _buildProgressCard(isDark),
          const SizedBox(height: 16),
          _buildGoalCard(isDark),
          const SizedBox(height: 16),
          Text('الأجزاء الثلاثون',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : _kPrimary)),
          const SizedBox(height: 10),
          _buildJuzGrid(isDark),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [_kPrimary, Color(0xFF2d6a4f)],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: _kPrimary.withOpacity(0.3),
            blurRadius: 15, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        // دائرة التقدم
        SizedBox(
          width: 90, height: 90,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(
              value: _progress,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(_kAccent),
              strokeWidth: 8,
            ),
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('${(_progress * 100).toInt()}%',
                  style: const TextStyle(color: Colors.white,
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ]),
          ]),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$_completedCount / 30 جزءاً',
                style: const TextStyle(color: Colors.white,
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('الختمات المكتملة: $_totalKhatmat',
                style: const TextStyle(color: _kAccent,
                    fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            if (_startDate.isNotEmpty)
              Text('بدأت: $_startDate',
                  style: const TextStyle(color: Colors.white60, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildProgressCard(bool isDark) {
    final remaining  = 30 - _completedCount;
    final daysNeeded = _dailyGoalJuz > 0 ? (remaining / _dailyGoalJuz).ceil() : 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
            blurRadius: 10)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('الإحصائيات',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 15,
                color: isDark ? Colors.white : _kPrimary)),
        const SizedBox(height: 12),
        Row(children: [
          _statChip('$_completedCount', 'مكتمل', Colors.green, isDark),
          const SizedBox(width: 10),
          _statChip('$remaining', 'متبقي', Colors.orange, isDark),
          const SizedBox(width: 10),
          _statChip('$daysNeeded', 'يوم', _kPrimary, isDark),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: _progress,
            minHeight: 10,
            backgroundColor: isDark ? Colors.grey[700] : Colors.grey[200],
            valueColor: const AlwaysStoppedAnimation<Color>(_kAccent),
          ),
        ),
      ]),
    );
  }

  Widget _statChip(String val, String lbl, Color c, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: c.withOpacity(isDark ? 0.15 : 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(children: [
          Text(val, style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.bold, color: c)),
          Text(lbl, style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.grey[400] : Colors.grey[600])),
        ]),
      ),
    );
  }

  Widget _buildGoalCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
        Text('هدفي اليومي',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : _kPrimary)),
        Row(children: [
          IconButton(
            icon: const Icon(Icons.remove_circle_outline, color: _kPrimary),
            onPressed: _dailyGoalJuz > 1
                ? () {
                    setState(() => _dailyGoalJuz--);
                    _save();
                  }
                : null,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: _kPrimary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('$_dailyGoalJuz جزء',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: _kPrimary),
            onPressed: _dailyGoalJuz < 5
                ? () {
                    setState(() => _dailyGoalJuz++);
                    _save();
                  }
                : null,
          ),
        ]),
      ]),
    );
  }

  Widget _buildJuzGrid(bool isDark) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1,
      ),
      itemCount: 30,
      itemBuilder: (_, i) {
        final done = _juzCompleted[i];
        return GestureDetector(
          onTap: () => _toggleJuz(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              gradient: done
                  ? const LinearGradient(
                      colors: [_kPrimary, Color(0xFF2d6a4f)])
                  : null,
              color: done
                  ? null
                  : isDark
                      ? const Color(0xFF2A2A2A)
                      : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: done
                  ? null
                  : Border.all(
                      color: isDark
                          ? Colors.grey[700]!
                          : Colors.grey[300]!),
              boxShadow: done
                  ? [BoxShadow(color: _kPrimary.withOpacity(0.3),
                        blurRadius: 8)]
                  : null,
            ),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
              if (done)
                const Icon(Icons.check_rounded,
                    color: _kAccent, size: 20)
              else
                Text('${i + 1}',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.grey[400] : Colors.grey[600])),
              if (done)
                Text('${i + 1}',
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 10)),
            ]),
          ),
        );
      },
    );
  }
}
