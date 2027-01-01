import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/asma_allah.dart';
import '../data/duaas.dart';
import '../services/adhan_sound.dart';
import '../services/review_service.dart';
import '../services/share_service.dart';
import '../services/tafsir.dart';
import '../utils/arabic_text.dart';
import '../widgets/kit.dart';

class DuaaScreen extends StatelessWidget {
  const DuaaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('الأدعية')),
      body: ListView.separated(
        padding: kPagePadding,
        itemCount: kDuaas.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final (title, text) = kDuaas[i];
          return AppCard(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 8, 16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(title,
                          style: TextStyle(
                              fontFamily: kDisplayFont, wordSpacing: 4,
                              fontSize: 19, color: p.primary)),
                    ),
                    IconButton(
                        tooltip: 'مشاركة',
                        onPressed: () => shareCard(context,
                            ShareCard(body: text, footer: title), '$title\n\n$text'),
                        icon: Icon(Icons.ios_share_rounded,
                            size: 20, color: p.muted)),
                  ]),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: Text(text,
                        style: TextStyle(
                            fontFamily: kNaskhFont,
                            fontSize: 22, height: 1.95, color: p.ink)),
                  ),
                ]),
          );
        },
      ),
    );
  }
}

class AsmaAllahScreen extends StatefulWidget {
  const AsmaAllahScreen({super.key});
  @override
  State<AsmaAllahScreen> createState() => _AsmaAllahScreenState();
}

class _AsmaAllahScreenState extends State<AsmaAllahScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textScaler = MediaQuery.textScalerOf(context);
    final q = arabicQuery(_query);
    final names = q == null
        ? kAsmaAllah
        : [
            for (final n in kAsmaAllah)
              if (FoldedText(n.$1).contains(q) || FoldedText(n.$2).contains(q)) n,
          ];
    return Scaffold(
      appBar: AppBar(title: const Text('أسماء الله الحسنى')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
                hintText: 'ابحث في الأسماء ومعانيها',
                prefixIcon: Icon(Icons.search_rounded)),
          ),
        ),
        Expanded(
          child: names.isEmpty
              ? const MessageView(
                  icon: Icons.search_off_rounded, text: 'لا يوجد اسم مطابق.')
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisExtent: 84 + textScaler.scale(46),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10),
                  itemCount: names.length,
                  itemBuilder: (_, i) => AppCard(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            child: Text(names[i].$1,
                                style: TextStyle(
                                    fontFamily: kNaskhFont,
                                    fontSize: 27, height: 1.7, color: p.primary)),
                          ),
                          Text(names[i].$2,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13, height: 1.5, color: p.muted)),
                        ]),
                  ),
                ),
        ),
      ]),
    );
  }
}

class AboutScreen extends StatelessWidget {
  static const version = '4.1.1';
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('عن دليلك')),
        body: ListView(padding: kPagePadding, children: [
          TilePanel(
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
            child: SizedBox(
              width: double.infinity,
              child: Column(children: [
                const LogoMark(size: 92),
                const SizedBox(height: 12),
                const Text('دليلك',
                    style: TextStyle(
                        fontFamily: kDisplayFont, wordSpacing: 4,
                        fontSize: 40, height: 1.2, color: Colors.white)),
                Text('الإصدار ${ar(version)}',
                    style: const TextStyle(color: Color(0xFFCFE0E0))),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          const AppCard(
            child: Text(
                'المصحف كاملاً، والمواقيت والقبلة والأذكار، كلها محسوبة ومحفوظة على جهازك. '
                'لا حساب ولا إعلانات، وموقعك لا يُرسل إلى خوادمنا.\n\n'
                'الإنترنت مطلوب لبثّ التلاوة أو تنزيلها، ولمعرفة اسم مدينتك من موقعك.',
                style: TextStyle(fontSize: 15.5, height: 1.9)),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('المصادر', style: TextStyle(fontSize: 15.5)),
              const SizedBox(height: 6),
              Text('${ar(Tafsir.credit)}\n\nالأذان\n${AdhanSound.credits}',
                  style: const TextStyle(fontSize: 13.5, height: 1.8)),
            ]),
          ),
          const SizedBox(height: 14),
          TileGroup(children: [
            const RowTile(
                icon: Icons.star_outline_rounded,
                title: 'قيّم التطبيق',
                onTap: ReviewService.openStoreListing),
            RowTile(
                icon: Icons.gavel_rounded,
                title: 'تراخيص الخطوط والمكتبات',
                onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'دليلك',
                    applicationVersion: ar(version))),
          ]),
        ]),
      );
}

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});
  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  static const _email = 'aalhalabi517@gmail.com';
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _message.text.trim();
    if (text.isEmpty) {
      showMessage(context, 'اكتب رسالتك أولاً');
      return;
    }
    final subject = Uri.encodeComponent('رسالة من تطبيق دليلك');
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(
          'mailto:$_email?subject=$subject&body=${Uri.encodeComponent(text)}'));
    } catch (e) {
      debugPrint('mailto failed: $e');
    }
    if (opened) return;
    await Clipboard.setData(const ClipboardData(text: _email));
    if (mounted) {
      showMessage(context, 'لا يوجد تطبيق بريد. نسخنا لك العنوان: $_email');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('راسلنا')),
        body: ListView(padding: kPagePadding, children: [
          const Text('وجدت خطأ في آية أو ذكر أو وقت صلاة؟ اكتب لنا أين وماذا رأيت.',
              style: TextStyle(fontSize: 15.5, height: 1.8)),
          const SizedBox(height: 16),
          TextField(
              controller: _message,
              minLines: 6,
              maxLines: 12,
              decoration: const InputDecoration(hintText: 'رسالتك')),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: _send, child: const Text('إرسال عبر البريد')),
        ]),
      );
}
