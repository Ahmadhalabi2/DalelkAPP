import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/khatma_plan.dart';
import '../services/quran_api.dart';
import '../widgets/khatma_plan_view.dart';
import '../widgets/kit.dart';

class QuranTrackerScreen extends StatefulWidget {
  const QuranTrackerScreen({super.key});
  @override
  State<QuranTrackerScreen> createState() => _QuranTrackerScreenState();
}

class _QuranTrackerScreenState extends State<QuranTrackerScreen> {
  static const _key = 'quran_tracker';
  List<bool> _done = List.filled(30, false);
  int _khatmat = 0;

  @override
  void initState() {
    super.initState();
    KhatmaPlan.current.addListener(_load); // إتمام الخطة يزيد عدد الختمات
    _load();
  }

  @override
  void dispose() {
    KhatmaPlan.current.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    final list = raw == null ? null : List<bool>.from(jsonDecode(raw) as List);
    if (!mounted) return;
    setState(() {
      if (list?.length == 30) _done = list!;
      _khatmat = prefs.getInt(KhatmaPlan.khatmatKey) ?? 0;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_done));
    await prefs.setInt(KhatmaPlan.khatmatKey, _khatmat);
  }

  Future<void> _toggle(int i) async {
    HapticFeedback.selectionClick();
    setState(() => _done = [..._done]..[i] = !_done[i]);
    if (!_done.every((d) => d)) return _save();
    setState(() {
      _khatmat++;
      _done = List.filled(30, false);
    });
    await _save();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ختمة مباركة'),
        content: Text(
            'أتممت الأجزاء الثلاثين. مجموع ختماتك: ${ar(_khatmat)}.\nبدأنا لك ختمة جديدة.',
            style: const TextStyle(height: 1.8)),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('الحمد لله')),
        ],
      ),
    );
  }

  Future<void> _reset() async {
    if (!await confirm(context,
        title: 'ختمة جديدة',
        body: 'تُمحى علامات الأجزاء الحالية ويبقى عدد ختماتك.',
        action: 'ابدأ من جديد')) {
      return;
    }
    setState(() => _done = List.filled(30, false));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final plan = KhatmaPlan.current.value;
    if (plan != null) return _planned(context, plan);
    final p = context.palette;
    final n = _done.where((d) => d).length;
    final next = _done.indexOf(false) + 1;
    return Scaffold(
      appBar: AppBar(title: const Text('متابعة الختمة'), actions: [
        IconButton(
            tooltip: 'ختمة جديدة',
            onPressed: n == 0 ? null : _reset,
            icon: const Icon(Icons.restart_alt_rounded)),
        const SizedBox(width: 6),
      ]),
      body: ListView(padding: kPagePadding, children: [
        TilePanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${ar(n)} من ${ar(30)} جزءاً',
                style: const TextStyle(
                    fontFamily: kDisplayFont, wordSpacing: 4, fontSize: 32, color: Colors.white)),
            const SizedBox(height: 10),
            LinearProgressIndicator(
                value: n / 30,
                minHeight: 7,
                borderRadius: BorderRadius.circular(4),
                color: kSaffron,
                backgroundColor: Colors.white24),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: Text('ختمات سابقة: ${ar(_khatmat)}',
                    style: const TextStyle(color: Color(0xFFCFE0E0))),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: Colors.white, foregroundColor: kPetrol),
                onPressed: () => Navigator.pushNamed(context,
                    '/quran/page/${QuranApi.getJuzStartPage(next)}'),
                child: Text('اقرأ الجزء ${ar(next)}'),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        TileGroup(children: [
          RowTile(
              icon: Icons.event_note_outlined,
              title: 'اختم قبل موعد',
              subtitle: 'حدّد التاريخ، ونقول لك كم تقرأ كل يوم ونذكّرك',
              onTap: () => editKhatmaPlan(context)),
        ]),
        const SectionTitle('علّم ما قرأت'),
        _grid(_done, _toggle),
        const SizedBox(height: 10),
        Text('اضغط رقم الجزء بعد قراءته.',
            textAlign: TextAlign.center, style: TextStyle(color: p.muted)),
      ]),
    );
  }

  static int _juzEnd(int i) =>
      i == 29 ? KhatmaPlan.total : QuranApi.getJuzStartPage(i + 2) - 1;

  /// مع الخطة: الأجزاء تتعلّم وحدها من الصفحة التي وصلها.
  Widget _planned(BuildContext context, KhatmaPlan plan) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('متابعة الختمة'), actions: [
        IconButton(
            tooltip: 'تعديل الخطة',
            onPressed: () => editKhatmaPlan(context),
            icon: const Icon(Icons.tune_rounded)),
        const SizedBox(width: 6),
      ]),
      body: ListView(padding: kPagePadding, children: [
        KhatmaPlanPanel(plan),
        const SectionTitle('الأجزاء'),
        _grid([for (var i = 0; i < 30; i++) plan.reached >= _juzEnd(i)],
            (i) => markReached(context, _juzEnd(i))),
        const SizedBox(height: 10),
        Text('تتقدّم الخطة وحدها وأنت تقرأ بالترتيب في التطبيق. وإن قرأت من مصحف ورقي فاضغط آخر جزء أتممته.',
            textAlign: TextAlign.center,
            style: TextStyle(height: 1.7, color: p.muted)),
        const SizedBox(height: 16),
        TileGroup(children: [
          RowTile(
              icon: Icons.notifications_outlined,
              title: 'موعد التذكير',
              subtitle: 'من الإعدادات، قسم الأذكار والورد',
              onTap: () => Navigator.pushNamed(context, '/settings')),
          RowTile(
              icon: Icons.close_rounded,
              title: 'إلغاء الخطة',
              subtitle: 'ختمات سابقة: ${ar(_khatmat)}',
              trailing: const SizedBox.shrink(),
              onTap: () async {
                if (await confirm(context,
                    title: 'إلغاء الخطة',
                    body: 'يُمحى مكان وصولك في الخطة ويتوقف تذكيرها.',
                    action: 'إلغاء الخطة')) {
                  await KhatmaPlan.cancel();
                }
              }),
        ]),
      ]),
    );
  }

  Widget _grid(List<bool> done, void Function(int) onTap) => GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < 30; i++)
              Semantics(
                button: true,
                checked: done[i],
                label: 'الجزء ${ar(i + 1)}',
                child: InkResponse(
                  onTap: () => onTap(i),
                  child: Center(
                      child: StarNumber(i + 1, size: 58, filled: done[i])),
                ),
              ),
          ],
        );
}
