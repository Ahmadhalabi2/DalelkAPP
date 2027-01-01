import 'package:flutter/material.dart';
import '../services/hijri_service.dart';
import '../services/khatma_plan.dart';
import '../services/reading_progress.dart';
import 'kit.dart';

/// بطاقة الرئيسية: ورد اليوم بضغطة واحدة. تختفي بلا خطة.
class KhatmaTodayCard extends StatelessWidget {
  const KhatmaTodayCard({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: KhatmaPlan.current,
        builder: (context, plan, _) {
          if (plan == null) return const SizedBox.shrink();
          final p = context.palette;
          final t = plan.on(DateTime.now());
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              onTap: () => Navigator.pushNamed(context,
                  t.doneToday ? '/quran-tracker' : '/quran/page/${t.nextPage}'),
              child: Row(children: [
                Icon(t.doneToday ? Icons.task_alt_rounded : Icons.event_note_outlined,
                    size: 30, color: p.primary),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.doneToday ? 'أتممت ورد اليوم' : 'ورد اليوم',
                            style: TextStyle(
                                fontFamily: kDisplayFont, wordSpacing: 4,
                                fontSize: 21, color: p.ink)),
                        Text(t.doneToday ? 'تقبّل الله منك' : t.summary,
                            style: TextStyle(
                                fontSize: 13.5, height: 1.6, color: p.muted)),
                      ]),
                ),
                Icon(Icons.chevron_right, color: p.muted, size: 20),
              ]),
            ),
          );
        },
      );
}

/// لوحة الخطة في شاشة الختمة.
class KhatmaPlanPanel extends StatelessWidget {
  final KhatmaPlan plan;
  const KhatmaPlanPanel(this.plan, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = plan.on(DateTime.now());
    const soft = TextStyle(height: 1.7, color: Color(0xFFCFE0E0));
    return TilePanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.doneToday ? 'أتممت ورد اليوم' : 'ورد اليوم',
            style: const TextStyle(
                fontFamily: kDisplayFont, wordSpacing: 4, fontSize: 30, color: Colors.white)),
        Text(t.doneToday ? 'تقبّل الله منك. وإن شئت فزد.' : t.summary,
            style: soft.copyWith(fontSize: 15.5, color: Colors.white)),
        const SizedBox(height: 14),
        LinearProgressIndicator(
            value: t.reached / KhatmaPlan.total,
            minHeight: 7,
            borderRadius: BorderRadius.circular(4),
            color: kSaffron,
            backgroundColor: Colors.white24),
        const SizedBox(height: 8),
        Text(
            '${ar(t.reached)} من ${ar(KhatmaPlan.total)} صفحة\n'
            '${t.overdue ? 'مضى موعد الختم، عدّله ليتوزّع الباقي' : 'الختم ${formatDate(t.end)}، ${t.daysLeft == 1 ? 'اليوم آخر يوم' : 'بقي ${days(t.daysLeft)}'}'}',
            style: soft),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 8, children: [
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Colors.white, foregroundColor: kPetrol),
            onPressed: () =>
                Navigator.pushNamed(context, '/quran/page/${t.nextPage}'),
            child: Text('اقرأ من ${ar(t.nextPage)}'),
          ),
          if (!t.doneToday)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54)),
              onPressed: () => markReached(context, t.target),
              child: const Text('أتممته'),
            ),
        ]),
      ]),
    );
  }
}

/// يسجّل الوصول إلى صفحة مع إمكان التراجع، فالضغطة الخطأ تضيّع مكانه.
Future<void> markReached(BuildContext context, int page) async {
  final before = KhatmaPlan.current.value!.reached;
  final messenger = ScaffoldMessenger.of(context);
  if (await KhatmaPlan.reach(page)) {
    if (context.mounted) await showKhatmaDone(context);
    return;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text('وصلت إلى صفحة ${ar(page)}'),
      duration: const Duration(seconds: 4),
      persist: false,
      action: SnackBarAction(
          textColor: kSaffron,
          label: 'تراجع',
          onPressed: () => KhatmaPlan.reach(before)),
    ));
}

Future<void> showKhatmaDone(BuildContext context) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ختمة مباركة'),
        content: const Text('أتممت القرآن كاملاً. تقبّل الله منك وجعله شفيعاً لك.',
            style: TextStyle(height: 1.8)),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('الحمد لله')),
        ],
      ),
    );

/// بدء خطة أو تعديلها: من أين، وحتى متى.
Future<void> editKhatmaPlan(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _PlanSheet(),
    );

class _PlanSheet extends StatefulWidget {
  const _PlanSheet();
  @override
  State<_PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<_PlanSheet> {
  final _now = DateTime.now();
  late final _ramadanEnd = KhatmaPlan.endOfRamadan(_now);
  late final _reached = KhatmaPlan.current.value?.reached ?? 0;

  /// ما قبل الصفحة التي يقرأ فيها الآن مقروء.
  late final _from = _reached > 0
      ? _reached
      : (ReadingProgress.lastPage.value ?? 1) - 1;
  late bool _continue = _reached > 0;
  late DateTime _end = KhatmaPlan.current.value?.end ?? _in(30);

  DateTime _in(int n) => DateTime(_now.year, _now.month, _now.day + n - 1);

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _end.isBefore(_now) ? _in(30) : _end,
      firstDate: _in(1),
      lastDate: _in(365 * 2),
    );
    if (d != null) setState(() => _end = d);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final presets = [
      (_ramadanEnd, 'نهاية رمضان'),
      (_in(30), '${ar(30)} يوماً'),
      (_in(60), '${ar(60)} يوماً'),
    ];
    final custom = presets.every((e) => daysBetween(e.$1, _end) != 0);
    final plan = KhatmaPlan(
        end: _end,
        reached: _continue ? _from : 0,
        base: _continue ? _from : 0,
        day: _now);
    Widget chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
        label: Text(label),
        showCheckmark: false,
        selected: selected,
        onSelected: (_) => onTap());
    Widget label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: TextStyle(fontSize: 15.5, color: p.ink)));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('خطة الختمة',
                  style: TextStyle(
                      fontFamily: kDisplayFont, wordSpacing: 4,
                      fontSize: 24, color: p.ink)),
              label('أختم قبل'),
              Wrap(spacing: 8, children: [
                for (final (date, text) in presets)
                  chip(text, daysBetween(date, _end) == 0,
                      () => setState(() => _end = date)),
                chip(custom ? formatDate(_end) : 'تاريخ آخر', custom, _pickDate),
              ]),
              if (_from > 0) ...[
                label('أبدأ من'),
                Wrap(spacing: 8, children: [
                  chip('أول المصحف', !_continue,
                      () => setState(() => _continue = false)),
                  chip('صفحة ${ar(_from + 1)}', _continue,
                      () => setState(() => _continue = true)),
                ]),
              ],
              const SizedBox(height: 20),
              Text(
                  '${KhatmaPlan.pages(plan.todayPages)} في اليوم، حتى ${formatDate(_end)}.\n'
                  'إن فاتك يوم وُزّع ورده على الأيام الباقية.',
                  style: TextStyle(height: 1.8, color: p.muted)),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  await KhatmaPlan.start(_end, from: plan.reached);
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text(KhatmaPlan.current.value == null
                    ? 'ابدأ الخطة'
                    : 'احفظ الخطة'),
              ),
            ]),
      ),
    );
  }
}
