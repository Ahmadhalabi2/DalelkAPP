import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/azkar_api.dart';
import '../services/share_service.dart';
import '../widgets/kit.dart';

class AzkarScreen extends StatelessWidget {
  const AzkarScreen({super.key});

  static const _tabs = [
    ('morning', 'الصباح'),
    ('evening', 'المساء'),
    ('sleep', 'النوم'),
    ('afterPrayer', 'بعد الصلاة'),
    ('tasbih', 'التسبيح'),
    ('general', 'عامة'),
  ];

  /// يفتح على أذكار الوقت الحالي.
  static int _initial(int hour) => switch (hour) {
        >= 3 && < 14 => 0,
        >= 14 && < 21 => 1,
        _ => 2,
      };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DefaultTabController(
      length: _tabs.length,
      initialIndex: _initial(DateTime.now().hour),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الأذكار'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerColor: p.line,
            labelStyle: const TextStyle(
                fontFamily: kTextFont, fontSize: 15, fontWeight: FontWeight.w600),
            tabs: [for (final (_, label) in _tabs) Tab(text: label)],
          ),
        ),
        body: FutureBuilder(
          future: AzkarApi.getAzkar(),
          builder: (context, snap) => snap.hasData
              ? TabBarView(children: [
                  for (final (key, _) in _tabs)
                    _ZikrList(snap.data![key] ?? const [], key: PageStorageKey(key)),
                ])
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _ZikrList extends StatefulWidget {
  final List<Zikr> azkar;
  const _ZikrList(this.azkar, {super.key});
  @override
  State<_ZikrList> createState() => _ZikrListState();
}

class _ZikrListState extends State<_ZikrList>
    with AutomaticKeepAliveClientMixin {
  late final _left = [for (final z in widget.azkar) z.count];

  @override
  bool get wantKeepAlive => true;

  void _tap(int i) {
    if (_left[i] == 0) return;
    setState(() => _left[i]--);
    _left[i] == 0
        ? HapticFeedback.mediumImpact()
        : HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = context.palette;
    final done = _left.where((n) => n == 0).length;
    return ListView.builder(
      padding: kPagePadding,
      itemCount: widget.azkar.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 14),
            child: Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                      value: done / widget.azkar.length,
                      minHeight: 6,
                      color: p.primary,
                      backgroundColor: p.tint),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                  done == widget.azkar.length
                      ? 'تقبّل الله'
                      : '${ar(done)} من ${ar(widget.azkar.length)}',
                  style: TextStyle(fontSize: 13.5, color: p.muted)),
            ]),
          );
        }
        final z = widget.azkar[i - 1];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _ZikrCard(z, left: _left[i - 1], onTap: () => _tap(i - 1)),
        );
      },
    );
  }
}

class _ZikrCard extends StatelessWidget {
  final Zikr zikr;
  final int left;
  final VoidCallback onTap;
  const _ZikrCard(this.zikr, {required this.left, required this.onTap});

  String get _asText => [
        zikr.text,
        '(${times(zikr.count)})',
        if (zikr.reference != null) ar(zikr.reference!),
      ].join('\n');

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final done = left == 0;
    return AppCard(
      onTap: onTap,
      color: done ? p.tint : null,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(zikr.text,
            style: TextStyle(
                fontFamily: kNaskhFont, fontSize: 22, height: 1.95, color: p.ink)),
        if (zikr.benefit != null || zikr.reference != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
                ar([?zikr.benefit, ?zikr.reference].join('. ')),
                style: TextStyle(fontSize: 13, height: 1.7, color: p.muted)),
          ),
        const SizedBox(height: 6),
        Row(children: [
          SizedBox.square(
            dimension: 46,
            child: Stack(fit: StackFit.expand, children: [
              CircularProgressIndicator(
                  value: 1 - left / zikr.count,
                  strokeWidth: 3,
                  color: p.primary,
                  backgroundColor: done ? p.surface : p.tint),
              Center(
                child: done
                    ? Icon(Icons.check_rounded, color: p.primary)
                    : Text(ar(left),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: p.primary)),
              ),
            ]),
          ),
          const Spacer(),
          IconButton(
              tooltip: 'نسخ',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _asText));
                showMessage(context, 'نُسخ الذكر');
              },
              icon: Icon(Icons.copy_rounded, size: 20, color: p.muted)),
          IconButton(
              tooltip: 'مشاركة',
              onPressed: () => shareText(_asText),
              icon: Icon(Icons.ios_share_rounded, size: 20, color: p.muted)),
        ]),
      ]),
    );
  }
}
