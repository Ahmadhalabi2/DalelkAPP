import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ألوان صفحة المصحف، مستقلة عن ألوان بقية التطبيق.
enum ReaderPaper {
  auto('تلقائي'),
  day('نهاري'),
  sepia('ورقي'),
  night('ليلي');

  final String label;
  const ReaderPaper(this.label);

  ReaderColors resolve(Brightness app) => switch (this) {
        auto => app == Brightness.dark ? _night : _day,
        day => _day,
        sepia => _sepia,
        night => _night,
      };

  static const _day = ReaderColors(Brightness.light, Color(0xFFFCFDFC),
      Color(0xFF0D1F24), Color(0xFF0F6E6E), Color(0xFFE4F0EE), Color(0xFF55696F));
  static const _sepia = ReaderColors(Brightness.light, Color(0xFFF5ECD8),
      Color(0xFF2B2013), Color(0xFF8A5A12), Color(0xFFEADDBF), Color(0xFF6E5C42));
  static const _night = ReaderColors(Brightness.dark, Color(0xFF081114),
      Color(0xFFD5DEDC), Color(0xFFD9A857), Color(0xFF14262C), Color(0xFF8CA0A5));
}

class ReaderColors {
  final Brightness brightness;
  final Color paper, ink, mark, tint, muted;
  const ReaderColors(
      this.brightness, this.paper, this.ink, this.mark, this.tint, this.muted);
}

/// إعدادات القراءة: الورق وحجم الخط (تلقائي يملأ الصفحة، أو يدوي).
class ReaderSettings extends ChangeNotifier {
  static const _paperKey = 'quran_paper';
  static const _sizeKey = 'quran_font_size';
  static const _fitKey = 'quran_fit_page';
  static const minSize = 18.0, maxSize = 44.0;

  ReaderPaper paper = ReaderPaper.auto;
  double fontSize = 24;
  bool fitPage = true;

  ReaderSettings([SharedPreferences? prefs]) {
    if (prefs == null) return;
    paper = ReaderPaper.values.asNameMap()[prefs.getString(_paperKey)] ??
        ReaderPaper.auto;
    fontSize = (prefs.getDouble(_sizeKey) ?? fontSize).clamp(minSize, maxSize);
    // من اختار حجماً بنفسه في إصدار سابق يبقى على اختياره
    fitPage = prefs.getBool(_fitKey) ?? !prefs.containsKey(_sizeKey);
  }

  Future<void> update({ReaderPaper? paper, double? fontSize, bool? fitPage}) async {
    this.paper = paper ?? this.paper;
    this.fontSize = fontSize ?? this.fontSize;
    this.fitPage = fitPage ?? this.fitPage;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_paperKey, this.paper.name);
    await prefs.setBool(_fitKey, this.fitPage);
    if (!this.fitPage) await prefs.setDouble(_sizeKey, this.fontSize);
  }
}
