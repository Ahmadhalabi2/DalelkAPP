import 'package:flutter/material.dart';
import '../widgets/kit.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  static const _groups = [
    [
      ('المسبحة', Icons.touch_app_outlined, '/masbaha'),
      ('الأدعية', Icons.volunteer_activism_outlined, '/duaa'),
      ('أسماء الله الحسنى', Icons.auto_awesome_outlined, '/asma-allah'),
      ('اتجاه القبلة', Icons.explore_outlined, '/qibla'),
    ],
    [
      ('رمضان', Icons.nightlight_outlined, '/ramadan'),
      ('العيد', Icons.celebration_outlined, '/eid'),
      ('التقويم والمناسبات', Icons.calendar_month_outlined, '/islamic-calendar'),
    ],
    [
      ('متابعة الختمة', Icons.task_alt_rounded, '/quran-tracker'),
      ('حفظ القرآن', Icons.psychology_outlined, '/memorize'),
      ('اختبر معلوماتك', Icons.quiz_outlined, '/quiz'),
    ],
    [
      ('الإعدادات', Icons.settings_outlined, '/settings'),
      ('عن دليلك', Icons.info_outline_rounded, '/about'),
      ('راسلنا', Icons.mail_outline_rounded, '/contact'),
    ],
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المزيد')),
        body: ListView(padding: kPagePadding, children: [
          for (final g in _groups) ...[
            TileGroup(children: [
              for (final (title, icon, route) in g)
                RowTile(
                    icon: icon,
                    title: title,
                    onTap: () => Navigator.pushNamed(context, route)),
            ]),
            const SizedBox(height: 14),
          ],
        ]),
      );
}
