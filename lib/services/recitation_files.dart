import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// تلاوات منزّلة على الجهاز، ليعمل الاستماع بلا إنترنت.
class RecitationFiles extends ChangeNotifier {
  RecitationFiles._();
  static final instance = RecitationFiles._();

  Directory? _root;

  /// السورة الجاري تنزيلها ونسبتها، أو null.
  (String, int)? active;
  double progress = 0;
  bool _cancelled = false;

  static String fileName(int surah, int ayah) =>
      '${'$surah'.padLeft(3, '0')}${'$ayah'.padLeft(3, '0')}.mp3';

  Future<File> file(String folder, int surah, int ayah) async {
    _root ??= Directory(
        '${(await getApplicationSupportDirectory()).path}/recitations');
    return File('${_root!.path}/$folder/${fileName(surah, ayah)}');
  }

  Future<bool> has(String folder, int surah, int ayahCount) async {
    for (var a = 1; a <= ayahCount; a++) {
      if (!await (await file(folder, surah, a)).exists()) return false;
    }
    return true;
  }

  Future<void> download(String folder, int surah, int ayahCount) async {
    if (active != null) return;
    active = (folder, surah);
    progress = 0;
    _cancelled = false;
    notifyListeners();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      var done = 0, next = 1;
      Future<void> worker() async {
        while (next <= ayahCount && !_cancelled) {
          final ayah = next++;
          final target = await file(folder, surah, ayah);
          if (!await target.exists()) await _fetch(client, folder, target);
          progress = ++done / ayahCount;
          notifyListeners();
        }
      }

      await Future.wait([for (var i = 0; i < 4; i++) worker()], eagerError: true);
    } finally {
      _cancelled = true; // يوقف بقية العمال عند الخطأ
      client.close(force: true);
      active = null;
      notifyListeners();
    }
  }

  void cancel() => _cancelled = true;

  Future<void> _fetch(HttpClient client, String folder, File target) async {
    final name = target.uri.pathSegments.last;
    final req =
        await client.getUrl(Uri.parse('https://everyayah.com/data/$folder/$name'));
    final res = await req.close().timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) {
      throw HttpException('${res.statusCode} $name');
    }
    await target.parent.create(recursive: true);
    // ملف مؤقت ثم تسمية، كي لا يبقى ملف ناقص عند انقطاع الشبكة
    final part = File('${target.path}.part');
    await res.pipe(part.openWrite());
    await part.rename(target.path);
  }

  Future<void> delete(String folder, int surah, int ayahCount) async {
    for (var a = 1; a <= ayahCount; a++) {
      final f = await file(folder, surah, a);
      if (await f.exists()) await f.delete();
    }
    notifyListeners();
  }
}
