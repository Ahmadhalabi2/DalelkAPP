import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/hijri_service.dart';
import '../services/prayer_state.dart';
import '../services/share_service.dart';
import '../widgets/kit.dart';

class EidScreen extends StatefulWidget {
  const EidScreen({super.key});
  @override
  State<EidScreen> createState() => _EidScreenState();
}

class _EidScreenState extends State<EidScreen> {
  static const _takbeer =
      'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، لَا إِلَهَ إِلَّا اللَّهُ\nاللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، وَلِلَّهِ الْحَمْدُ';
  static const _greetings = [
    'تقبّل الله منا ومنكم صالح الأعمال',
    'كل عام وأنتم بخير',
    'أعاده الله علينا وعليكم بالخير واليُمن والبركات',
  ];
  static const _sunan = [
    'أخرج زكاة الفطر قبل الصلاة',
    'اغتسل والبس أحسن ثيابك',
    'كُل تمرات وتراً قبل الخروج إلى صلاة عيد الفطر',
    'كبّر في طريقك إلى المصلّى',
    'اذهب من طريق وعُد من آخر',
    'صِل رحمك وهنّئ أهلك وجيرانك',
  ];
  final _name = TextEditingController();
  int _greeting = 0;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final now = context.watch<PrayerState>().now;
    final h = HijriService.of(now);
    // بعد أيام الفطر وحتى نهاية التشريق يكون العيد المقصود هو الأضحى
    final adha = h.month == 11 ||
        (h.month == 10 && h.day > 3) ||
        (h.month == 12 && h.day <= 13);
    final date = adha
        ? HijriService.toGregorian(h.year, 12, 10)
        : HijriService.toGregorian(h.month == 12 ? h.year + 1 : h.year, 10, 1);
    final left = daysBetween(now, date);
    final title = adha ? 'عيد أضحى مبارك' : 'عيد فطر مبارك';
    final name = _name.text.trim();
    final card = ShareCard(
      title: title,
      body: _greetings[_greeting],
      footer: name.isEmpty ? null : name,
      lanterns: true,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('العيد')),
      body: ListView(padding: kPagePadding, children: [
        if (left > 0) ...[
          AppCard(
            color: p.tint,
            child: Text(
                '${adha ? 'عيد الأضحى' : 'عيد الفطر'} بعد ${inDays(left)}، ${kWeekdays[date.weekday - 1]} ${formatDate(date)}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.7, color: p.ink)),
          ),
          const SizedBox(height: 14),
        ],
        TilePanel(
          child: SizedBox(
            width: double.infinity,
            child: Column(children: [
              const Text('تكبيرات العيد', style: TextStyle(color: kSaffron)),
              const Text(_takbeer,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: kNaskhFont,
                      fontSize: 23, height: 2.05, color: Colors.white)),
            ]),
          ),
        ),
        const SectionTitle('بطاقة تهنئة'),
        ClipRRect(borderRadius: BorderRadius.circular(18), child: card),
        const SizedBox(height: 14),
        TextField(
          controller: _name,
          maxLength: 30,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
              hintText: 'اسمك أو اسم عائلتك على البطاقة', counterText: ''),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(
                  () => _greeting = (_greeting + 1) % _greetings.length),
              child: const Text('عبارة أخرى'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: () => shareCard(context, card,
                  [title, _greetings[_greeting], if (name.isNotEmpty) name].join('\n')),
              child: const Text('شارك البطاقة'),
            ),
          ),
        ]),
        SectionTitle(adha ? 'صباح العيد' : 'صباح عيد الفطر'),
        TileGroup(children: [
          for (final (i, s) in _sunan.indexed)
            if (!adha || (i != 0 && i != 2))
              RowTile(icon: Icons.check_rounded, title: s),
        ]),
      ]),
    );
  }
}
