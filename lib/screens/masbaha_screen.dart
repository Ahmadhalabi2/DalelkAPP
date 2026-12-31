import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/azkar_api.dart';
import '../widgets/kit.dart';

class MasbahaScreen extends StatefulWidget {
  const MasbahaScreen({super.key});
  @override
  State<MasbahaScreen> createState() => _MasbahaScreenState();
}

class _MasbahaScreenState extends State<MasbahaScreen> {
  static const _countKey = 'masbaha_count';
  static const _totalKey = 'masbaha_total';
  static const _targetKey = 'masbaha_target';
  static const _zikrKey = 'masbaha_zikr_index';
  static const _targets = [33, 99, 100, 1000];

  int count = 0;
  int target = 33;
  int totalCount = 0;
  int _todayCount = 0;
  int _zikr = 0;
  DateTime _day = DateTime.now();
  List<Zikr> _list = const [];
  List<int> _week = List.filled(7, 0);
  SharedPreferences? _prefs;

  static String _dayKey(DateTime d) =>
      'tasbih_day_${d.year}_${d.month}_${d.day}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await AzkarApi.getTasbih();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _list = list;
      count = prefs.getInt(_countKey) ?? 0;
      totalCount = prefs.getInt(_totalKey) ?? 0;
      target = prefs.getInt(_targetKey) ?? 33;
      _zikr = (prefs.getInt(_zikrKey) ?? 0).clamp(0, list.length - 1);
      _todayCount = prefs.getInt(_dayKey(_day)) ?? 0;
      _week = [
        for (var i = 6; i >= 0; i--)
          prefs.getInt(_dayKey(DateTime(_day.year, _day.month, _day.day - i))) ?? 0,
      ];
    });
  }

  void _save() {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.setInt(_countKey, count);
    prefs.setInt(_totalKey, totalCount);
    prefs.setInt(_targetKey, target);
    prefs.setInt(_zikrKey, _zikr);
    prefs.setInt(_dayKey(_day), _todayCount);
  }

  void increment() {
    if (_prefs == null) return;
    final now = DateTime.now();
    if (!DateUtils.isSameDay(now, _day)) {
      _day = now;
      _todayCount = 0;
      _week = [..._week.skip(1), 0];
    }
    setState(() {
      count = count >= target ? 1 : count + 1;
      totalCount++;
      _todayCount++;
      _week.last = _todayCount;
    });
    _save();
    count == target ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
  }

  Future<void> _reset() async {
    if (!await confirm(context,
        title: 'تصفير العدّاد',
        body: 'يعود العدّاد والمجموع إلى الصفر. سجلّ الأسبوع يبقى كما هو.',
        action: 'تصفير')) {
      return;
    }
    setState(() {
      count = 0;
      totalCount = 0;
    });
    _save();
  }

  void _chooseZikr() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => FractionallySizedBox(
          heightFactor: .7,
          child: ListView.separated(
            itemCount: _list.length,
            separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
            itemBuilder: (_, i) => ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              title: Text(_list[i].text,
                  style: const TextStyle(
                      fontFamily: kNaskhFont, fontSize: 19, height: 1.8)),
              trailing: i == _zikr
                  ? Icon(Icons.check_rounded, color: ctx.palette.primary)
                  : Text(ar(_list[i].count)),
              onTap: () {
                setState(() {
                  _zikr = i;
                  target = _list[i].count;
                  count = 0;
                });
                _save();
                Navigator.pop(ctx);
              },
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final width = MediaQuery.sizeOf(context).width;
    final ring = min(width * .74, 300.0);
    return Scaffold(
      appBar: AppBar(
        title: const Text('المسبحة'),
        actions: [
          IconButton(
              tooltip: 'تصفير العدّاد',
              onPressed: _reset,
              icon: const Icon(Icons.restart_alt_rounded)),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(padding: kPagePadding, children: [
        AppCard(
          onTap: _chooseZikr,
          child: Row(children: [
            Expanded(
              child: Text(_list.isEmpty ? '' : _list[_zikr].text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: kNaskhFont,
                      fontSize: 23, height: 1.8, color: p.ink)),
            ),
            Icon(Icons.unfold_more_rounded, color: p.muted),
          ]),
        ),
        const SizedBox(height: 26),
        Center(
          child: Semantics(
            button: true,
            label: 'تسبيح، ${ar(count)} من ${ar(target)}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: increment,
              child: ExcludeSemantics(
                child: SizedBox.square(
                  dimension: ring,
                  child: CustomPaint(
                    painter: _BeadsPainter(
                        progress: count / target,
                        on: p.primary,
                        off: p.line,
                        core: kPetrol),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(ar(count),
                              style: TextStyle(
                                  fontFamily: kDisplayFont, wordSpacing: 4,
                                  fontSize: ring * .25,
                                  height: 1.1,
                                  color: Colors.white)),
                          Text('من ${ar(target)}',
                              style: const TextStyle(
                                  fontSize: 15, color: Color(0xFFCFE0E0))),
                        ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 26),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (final n in {..._targets, target})
              ChoiceChip(
                label: Text(ar(n)),
                selected: n == target,
                showCheckmark: false,
                onSelected: (_) {
                  setState(() {
                    target = n;
                    count = 0;
                  });
                  _save();
                },
              ),
          ],
        ),
        SectionTitle('هذا الأسبوع',
            trailing: Text('المجموع ${ar(totalCount)}',
                style: TextStyle(fontSize: 14, color: p.muted))),
        AppCard(child: _WeekBars(_week, _day)),
      ]),
    );
  }
}

/// ٣٣ حبّة حول الزر، تُضاء بنسبة التقدّم في الدورة.
class _BeadsPainter extends CustomPainter {
  final double progress;
  final Color on, off, core;
  const _BeadsPainter(
      {required this.progress, required this.on, required this.off, required this.core});

  @override
  void paint(Canvas canvas, Size size) {
    const n = 33;
    final c = size.center(Offset.zero), r = size.width / 2;
    canvas.drawPath(khatamPath(c, r * .84), Paint()..color = core);
    final lit = (progress * n).floor();
    for (var i = 0; i < n; i++) {
      final a = -pi / 2 - i * 2 * pi / n; // عكس عقارب الساعة، مع اتجاه القراءة
      canvas.drawCircle(c + Offset(cos(a), sin(a)) * (r - 7), 6.2,
          Paint()..color = i < lit ? on : off);
    }
  }

  @override
  bool shouldRepaint(_BeadsPainter old) =>
      old.progress != progress || old.on != on;
}

class _WeekBars extends StatelessWidget {
  final List<int> values;
  final DateTime today;
  const _WeekBars(this.values, this.today);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final top = max(1, values.reduce(max));
    return SizedBox(
      height: 132,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final (i, v) in values.indexed)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(v == 0 ? '' : ar(v),
                  style: TextStyle(fontSize: 12, color: p.muted)),
              const SizedBox(height: 4),
              Container(
                height: 3 + 72 * v / top,
                margin: const EdgeInsets.symmetric(horizontal: 9),
                decoration: BoxDecoration(
                    color: i == 6 ? p.primary : p.primary.withValues(alpha: .35),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(5))),
              ),
              const SizedBox(height: 6),
              Text(
                  i == 6
                      ? 'اليوم'
                      : kWeekdays[DateTime(today.year, today.month,
                                  today.day - 6 + i)
                              .weekday -
                          1].replaceFirst('ال', ''),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: TextStyle(fontSize: 11, color: p.muted)),
            ]),
          ),
      ]),
    );
  }
}
