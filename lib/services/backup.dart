import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// الملف ليس نسخة من دليلك، أو تالف.
class BackupInvalid implements Exception {}

/// نسخة من كل ما يحفظه التطبيق (العلامة والختمة والمسبحة والإعدادات) في ملف يختار المستخدم مكانه.
class Backup {
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static const _channel = MethodChannel('dalelk/backup');

  static Future<String> encode() async {
    final prefs = await SharedPreferences.getInstance();
    return jsonEncode({
      'app': 'dalelk',
      'version': 1,
      'data': {for (final k in prefs.getKeys()) k: prefs.get(k)},
    });
  }

  /// يستبدل المحفوظ كله. يفحص الملف كاملاً قبل أن يمسّ شيئاً.
  static Future<void> restore(String text) async {
    final Map<String, Object> data;
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['app'] != 'dalelk' || j['version'] != 1) throw BackupInvalid();
      data = (j['data'] as Map<String, dynamic>).map((k, v) => MapEntry(
          k,
          switch (v) {
            bool() || int() || double() || String() => v as Object,
            List() => List<String>.from(v),
            _ => throw BackupInvalid(),
          }));
    } catch (_) {
      throw BackupInvalid();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    for (final MapEntry(key: k, value: v) in data.entries) {
      await switch (v) {
        bool() => prefs.setBool(k, v),
        int() => prefs.setInt(k, v),
        double() => prefs.setDouble(k, v),
        String() => prefs.setString(k, v),
        _ => prefs.setStringList(k, v as List<String>),
      };
    }
  }

  /// يعيد false إذا ألغى المستخدم اختيار المكان.
  static Future<bool> save() async {
    final d = DateTime.now().toIso8601String().substring(0, 10);
    return await _channel.invokeMethod<bool>(
            'save', {'name': 'dalelk-$d.json', 'text': await encode()}) ??
        false;
  }

  /// يعيد نص الملف الذي اختاره، أو null إذا ألغى.
  static Future<String?> pick() => _channel.invokeMethod<String>('open');
}
