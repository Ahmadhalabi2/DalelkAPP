import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../services/prayer_state.dart';
import '../widgets/app_shell.dart';
import '../widgets/kit.dart';
import 'city_picker.dart';

/// أول تشغيل: خطوتان فقط تحتاجهما تنبيهات الصلاة لتعمل، وكلاهما قابل للتأجيل.
class OnboardingScreen extends StatefulWidget {
  static const doneKey = 'onboarded';
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _notified = false;

  Future<void> _allowNotifications() async {
    await NotificationService.requestPermissions();
    final s = await NotificationService.getPermissionsStatus();
    if (!mounted) return;
    setState(() => _notified = s['notification']!);
    if (!_notified) {
      showMessage(context, 'التنبيهات مغلقة. يمكنك تفعيلها لاحقاً من الإعدادات.');
    }
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(OnboardingScreen.doneKey, true);
    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute<void>(builder: (_) => const AppShell()));
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<PrayerState>().location;
    return AnnotatedRegion(
      value: overlayFor(Brightness.dark),
      child: Scaffold(
        backgroundColor: kPetrol,
        body: CustomPaint(
          painter: TilePattern(Colors.white.withValues(alpha: .05), cell: 72),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(height: 8),
                        const Column(children: [
                          LogoMark(size: 124),
                          SizedBox(height: 20),
                          Text('دليلك',
                              style: TextStyle(
                                  fontFamily: kDisplayFont, wordSpacing: 4,
                                  fontSize: 52, height: 1.2, color: Colors.white)),
                          Text('المصحف والمواقيت والأذكار، حتى بلا إنترنت.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 16, height: 1.8, color: Color(0xFFCFE0E0))),
                        ]),
                        Column(children: [
                          const SizedBox(height: 32),
                          _Step(
                            icon: Icons.place_outlined,
                            title: loc == null
                                ? 'حدّد مدينتك'
                                : 'مدينتك: ${loc.city.isEmpty ? 'موقعك الحالي' : loc.city}',
                            body: 'لحساب المواقيت والقبلة على جهازك.',
                            done: loc != null,
                            onTap: () => pickCity(context),
                          ),
                          const SizedBox(height: 12),
                          if (NotificationService.supported) _Step(
                            icon: Icons.notifications_none_rounded,
                            title: _notified ? 'التنبيهات مفعّلة' : 'فعّل التنبيهات',
                            body: 'ليصلك وقت الصلاة ولو كان التطبيق مغلقاً.',
                            done: _notified,
                            onTap: _allowNotifications,
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _finish,
                              style: FilledButton.styleFrom(
                                  backgroundColor: kSaffron,
                                  foregroundColor: const Color(0xFF1B1204)),
                              child: Text(loc != null &&
                                      (_notified || !NotificationService.supported)
                                  ? 'ابدأ'
                                  : 'ابدأ وأكمل لاحقاً'),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String title, body;
  final bool done;
  final VoidCallback onTap;
  const _Step({
    required this.icon,
    required this.title,
    required this.body,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => AppCard(
        color: const Color(0xFF1A4A57),
        onTap: onTap,
        child: Row(children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                  Text(body,
                      style: const TextStyle(
                          fontSize: 13.5, height: 1.6, color: Color(0xFFCFE0E0))),
                ]),
          ),
          Icon(done ? Icons.check_circle_rounded : Icons.chevron_right,
              color: done ? kSaffron : Colors.white),
        ]),
      );
}
