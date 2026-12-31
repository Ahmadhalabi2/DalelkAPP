import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';
import '../widgets/kit.dart';

Future<void> shareText(String text) =>
    SharePlus.instance.share(ShareParams(text: text));

String ayahAsText(Ayah a) =>
    '﴿${a.text}﴾\n[${a.surahName}: ${ar(a.numberInSurah)}]';

/// يعرض البطاقة كما ستُرسل، ثم يشاركها صورة.
Future<void> shareCard(BuildContext context, Widget card, String text) {
  final key = GlobalKey();
  var busy = false;
  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            RepaintBoundary(key: key, child: card),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      setState(() => busy = true);
                      try {
                        await _shareImage(key, text);
                      } catch (e) {
                        debugPrint('Share image failed: $e');
                        await shareText(text);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
              icon: const Icon(Icons.ios_share_rounded),
              label: const Text('مشاركة'),
            ),
          ]),
        ),
      ),
    ),
  );
}

Future<void> _shareImage(GlobalKey key, String text) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 3);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  final file = File('${(await getTemporaryDirectory()).path}/dalelk_share.png');
  await file.writeAsBytes(data!.buffer.asUint8List());
  await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'image/png')], text: text));
}

Future<void> shareAyah(BuildContext context, Ayah a) => shareCard(
      context,
      ShareCard(
        body: a.displayText,
        font: kQuranFont,
        footer: '${a.surahName}، الآية ${ar(a.numberInSurah)}',
      ),
      ayahAsText(a),
    );

/// بطاقة بترولية بنقش القاشاني والشعار، للآيات والأذكار وتهنئة العيد.
class ShareCard extends StatelessWidget {
  final String? title;
  final String body;
  final String? footer;
  final String font;
  final bool lanterns;
  const ShareCard({
    super.key,
    this.title,
    required this.body,
    this.footer,
    this.font = kNaskhFont,
    this.lanterns = false,
  });

  @override
  Widget build(BuildContext context) => TilePanel(
        radius: 0,
        lanterns: lanterns,
        padding: EdgeInsets.fromLTRB(28, lanterns ? 104 : 32, 28, 24),
        child: SizedBox(
          width: double.infinity,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (title != null)
              Text(title!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: kDisplayFont, wordSpacing: 4,
                      fontSize: 38, height: 1.4, color: Colors.white)),
            Text(body,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: font,
                    fontSize: body.length > 260 ? 18 : 23,
                    height: 2.1,
                    color: Colors.white)),
            if (footer != null) ...[
              const SizedBox(height: 14),
              Text(footer!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, color: kSaffron)),
            ],
            const SizedBox(height: 26),
            const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              LogoMark(size: 22),
              SizedBox(width: 8),
              Text('دليلك',
                  style: TextStyle(
                      fontFamily: kDisplayFont, wordSpacing: 4, fontSize: 17, color: Colors.white)),
            ]),
          ]),
        ),
      );
}
