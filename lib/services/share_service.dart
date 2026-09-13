import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class ShareService {
  /// يلتقط أي Widget كـ PNG ويشاركه
  static Future<void> shareWidget({
    required GlobalKey repaintKey,
    required String text,
    String subject = 'من تطبيق دليلك',
  }) async {
    try {
      final boundary = repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final bytes = byteData.buffer.asUint8List();
      final dir   = await getTemporaryDirectory();
      final file  = File('${dir.path}/dalelk_share.png');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: text,
        subject: subject,
      );
    } catch (e) {
      debugPrint('Share error: $e');
      // fallback: share text only
      await Share.share(text, subject: subject);
    }
  }

  /// مشاركة نص فقط
  static Future<void> shareText(String text,
      {String subject = 'من تطبيق دليلك'}) async {
    await Share.share(text, subject: subject);
  }
}

/// Widget يُغلّف المحتوى لالتقاط صورته
class ShareableWidget extends StatelessWidget {
  final GlobalKey repaintKey;
  final Widget child;

  const ShareableWidget(
      {super.key, required this.repaintKey, required this.child});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(key: repaintKey, child: child);
  }
}

/// بطاقة الآية القابلة للمشاركة كصورة
class AyahShareCard extends StatelessWidget {
  final String ayahText;
  final String surahName;
  final int    ayahNumber;

  const AyahShareCard({
    super.key,
    required this.ayahText,
    required this.surahName,
    required this.ayahNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0d2018), Color(0xFF1b4332), Color(0xFF0d2018)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC5A059).withOpacity(0.4), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // أيقونة التطبيق
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Icon(Icons.mosque_rounded, color: Color(0xFFC5A059), size: 22),
            Text('دليلك',
                style: const TextStyle(
                    fontFamily: 'Amiri', color: Color(0xFFC5A059),
                    fontSize: 16, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 20),
          // خط زخرفي
          Container(height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.transparent,
                  const Color(0xFFC5A059).withOpacity(0.6),
                  Colors.transparent,
                ]),
              )),
          const SizedBox(height: 20),
          // نص الآية
          Text(
            ayahText,
            style: const TextStyle(
              fontFamily: 'Amiri',
              fontSize: 22,
              color: Colors.white,
              height: 2.0,
            ),
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 20),
          Container(height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.transparent,
                  const Color(0xFFC5A059).withOpacity(0.6),
                  Colors.transparent,
                ]),
              )),
          const SizedBox(height: 14),
          // مرجع الآية
          Text(
            'سورة $surahName • آية $ayahNumber',
            style: const TextStyle(
                color: Color(0xFFC5A059),
                fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
