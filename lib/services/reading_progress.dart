import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// آخر صفحة قُرئت (تُحفظ وحدها) والعلامة التي يضعها المستخدم بنفسه.
class ReadingProgress {
  static const _lastKey = 'quran_last_read';
  static const _bookmarkKey = 'last_quran_page'; // اسم المفتاح من الإصدارات السابقة

  static final lastPage = ValueNotifier<int?>(null);
  static final bookmark = ValueNotifier<int?>(null);

  static void read(SharedPreferences prefs) {
    bookmark.value = prefs.getInt(_bookmarkKey);
    lastPage.value = prefs.getInt(_lastKey) ?? bookmark.value;
  }

  static Future<void> saveLast(int page) async {
    lastPage.value = page;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastKey, page);
  }

  static Future<void> toggleBookmark(int page) async {
    final remove = bookmark.value == page;
    bookmark.value = remove ? null : page;
    final prefs = await SharedPreferences.getInstance();
    await (remove
        ? prefs.remove(_bookmarkKey)
        : prefs.setInt(_bookmarkKey, page));
  }
}
