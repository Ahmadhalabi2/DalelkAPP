import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class QuranApi {
  static const String baseUrl = 'https://api.alquran.cloud/v1';
  static const String _surahsCacheKey = 'surahs_cache';
  static const Duration _cacheDuration = Duration(days: 7);

  // Juz to starting page mapping (based on standard Mushaf pagination)
  static const Map<int, int> juzStartPages = {
    1: 1,
    2: 22,
    3: 42,
    4: 62,
    5: 82,
    6: 102,
    7: 122,
    8: 142,
    9: 162,
    10: 182,
    11: 202,
    12: 222,
    13: 242,
    14: 262,
    15: 282,
    16: 302,
    17: 322,
    18: 342,
    19: 362,
    20: 382,
    21: 402,
    22: 422,
    23: 442,
    24: 462,
    25: 482,
    26: 502,
    27: 522,
    28: 542,
    29: 562,
    30: 582,
  };

  // Juz to starting surah mapping
  static const Map<int, int> juzStartSurahs = {
    1: 1,    // Al-Fatiha
    2: 2,    // Al-Baqarah
    3: 2,    // Al-Baqarah (continued)
    4: 3,    // Al-Imran
    5: 4,    // An-Nisa
    6: 4,    // An-Nisa (continued)
    7: 5,    // Al-Ma'idah
    8: 6,    // Al-An'am
    9: 7,    // Al-A'raf
    10: 8,   // Al-Anfal
    11: 9,   // At-Tawbah
    12: 11,  // Hud
    13: 12,  // Yusuf
    14: 15,  // Al-Hijr
    15: 17,  // Al-Isra
    16: 18,  // Al-Kahf
    17: 21,  // Al-Anbiya
    18: 23,  // Al-Mu'minun
    19: 25,  // Al-Furqan
    20: 27,  // An-Naml
    21: 29,  // Al-Ankabut
    22: 33,  // Al-Ahzab
    23: 36,  // Ya-Sin
    24: 39,  // Az-Zumar
    25: 42,  // Ash-Shura
    26: 46,  // Al-Ahqaf
    27: 51,  // Ad-Dhariyat
    28: 58,  // Al-Mujadila
    29: 67,  // Al-Mulk
    30: 78,  // An-Naba
  };

  // Get the starting page for a specific Juz
  static int getJuzStartPage(int juz) {
    return juzStartPages[juz] ?? 1;
  }

  // Get the starting surah number for a specific Juz
  static int getJuzStartSurah(int juz) {
    return juzStartSurahs[juz] ?? 1;
  }

  // Get Juz info
  static Map<String, dynamic> getJuzInfo(int juz) {
    return {
      'juzNumber': juz,
      'startPage': getJuzStartPage(juz),
      'startSurah': getJuzStartSurah(juz),
      'endPage': juz < 30 ? getJuzStartPage(juz + 1) - 1 : 604,
    };
  }

  // Load surah list - loads from LOCAL first (fast!)
  static Future<List<Surah>> getAllSurahs() async {
    // 1. Try local first (instant)
    try {
      final localSurahs = await _loadSurahsFromLocal();
      if (localSurahs.isNotEmpty) {
        debugPrint('Loaded from local: ${localSurahs.length} surahs');
        return localSurahs;
      }
    } catch (e) {
      debugPrint('Local load failed: $e');
    }
    
    // 2. Try cache
    try {
      final cachedData = await _getCachedSurahs();
      if (cachedData != null) {
        debugPrint('Loaded from cache: ${cachedData.length} surahs');
        return cachedData;
      }
    } catch (e) {
      debugPrint('Cache load failed: $e');
    }
    
    // 3. Try API as last resort
    try {
      final response = await http.get(Uri.parse('$baseUrl/surah')).timeout(
        const Duration(seconds: 5),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));
        final surahs = (data['data'] as List)
            .map((surah) => Surah.fromJson(surah))
            .toList();
        await _cacheSurahs(surahs);
        debugPrint('Loaded from API: ${surahs.length} surahs');
        return surahs;
      }
    } catch (e) {
      debugPrint('API error: $e');
    }
    
    throw Exception('فشل تحميل السور');
  }

  // Load full surah with verses
  static Future<Map<String, dynamic>> getSurah(int number) async {
    // Try local first
    try {
      final surah = await _loadSurahFromLocal(number);
      if (surah.isNotEmpty) return surah;
    } catch (e) {
      debugPrint('Local surah load failed: $e');
    }
    
    // Try API
    try {
      final response = await http.get(Uri.parse('$baseUrl/surah/$number')).timeout(
        const Duration(seconds: 5),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));
        return data['data'];
      }
    } catch (e) {
      debugPrint('API surah error: $e');
    }
    
    throw Exception('فشل تحميل السورة');
  }

  static Future<List<Ayah>> getSurahAyahs(int number) async {
    final surahData = await getSurah(number);
    return (surahData['ayahs'] as List).map((ayah) {
      final cleanText = _cleanAyahText(ayah['text']);
      return Ayah.fromJson({...ayah, 'text': cleanText}, number);
    }).toList();
  }

  static Future<Map<int, List<Ayah>>> getAllPagesAyahs() async {
    try {
      return await _loadAllPagesFromLocal();
    } catch (e) {
      debugPrint('Local pages load failed: $e');
    }
    
    try {
      final response = await http.get(Uri.parse('$baseUrl/quran/quran-uthmani')).timeout(
        const Duration(seconds: 15),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));
        final surahs = data['data']['surahs'] as List;
        return _parsePagesFromSurahs(surahs);
      }
    } catch (e) {
      debugPrint('API pages error: $e');
    }
    
    throw Exception('فشل تحميل الصفحات');
  }

  static Map<int, List<Ayah>> _parsePagesFromSurahs(List surahs) {
    Map<int, List<Ayah>> pagesAyahs = {};
    for (var surah in surahs) {
      int surahNumber = surah['number'];
      String surahName = Ayah.getSurahName(surahNumber);
      for (var ayahData in surah['ayahs']) {
        int pageNum = ayahData['page'] ?? 1;
        int juzNum = ayahData['juz'] ?? _calculateJuzFromPage(pageNum);
        if (!pagesAyahs.containsKey(pageNum)) {
          pagesAyahs[pageNum] = [];
        }
        String cleanText = _cleanAyahText(ayahData['text']);
        pagesAyahs[pageNum]!.add(Ayah(
          number: ayahData['number'],
          text: cleanText,
          numberInSurah: ayahData['numberInSurah'],
          surahNumber: surahNumber,
          juzNumber: juzNum,
          hizbNumber: ayahData['hizbQuarter'] ?? ((pageNum - 1) ~/ 4) + 1,
          pageNumber: pageNum,
          surahName: surahName,
        ));
      }
    }
    return pagesAyahs;
  }

  // Calculate Juz number from page number
  static int _calculateJuzFromPage(int page) {
    for (int i = 30; i >= 1; i--) {
      if (page >= juzStartPages[i]!) {
        return i;
      }
    }
    return 1;
  }

  static Future<Map<int, List<Ayah>>> _loadAllPagesFromLocal() async {
    final String jsonString = await rootBundle.loadString('assets/json/quran_uthmani.json');
    final data = json.decode(jsonString);
    final surahs = data['data']['surahs'] as List;
    return _parsePagesFromSurahs(surahs);
  }

  static String _cleanAyahText(String text) {
    return text
        .replaceAll(RegExp(r'[\u0660-\u0669\u06f0-\u06f90-9]'), '')
        .replaceAll('﴿', '')
        .replaceAll('﴾', '')
        .trim();
  }

  // Cache methods
  static Future<void> _cacheSurahs(List<Surah> surahs) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = surahs.map((s) => {
      'number': s.number,
      'name': s.name,
      'englishName': s.englishName,
      'revelationType': s.revelationType,
      'numberOfAyahs': s.numberOfAyahs,
      'juz': s.juz,
    }).toList();
    
    await prefs.setString(_surahsCacheKey, json.encode({
      'data': jsonList,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    }));
  }

  static Future<List<Surah>?> _getCachedSurahs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_surahsCacheKey);
      if (cached != null) {
        final data = json.decode(cached);
        final timestamp = data['timestamp'] as int;
        if (DateTime.now().millisecondsSinceEpoch - timestamp < _cacheDuration.inMilliseconds) {
          return (data['data'] as List).map((s) => Surah.fromJson(s)).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  // Local fallback
  static Future<List<Surah>> _loadSurahsFromLocal() async {
    final String jsonString = await rootBundle.loadString('assets/json/quran_uthmani.json');
    final data = json.decode(jsonString);
    final surahs = (data['data']['surahs'] as List).map((s) => Surah.fromJson(s)).toList();
    return surahs;
  }

  static Future<Map<String, dynamic>> _loadSurahFromLocal(int number) async {
    final String jsonString = await rootBundle.loadString('assets/json/quran_uthmani.json');
    final data = json.decode(jsonString);
    final surahs = data['data']['surahs'] as List;
    final surah = surahs.firstWhere(
      (s) => s['number'] == number,
      orElse: () => throw Exception('Surah not found'),
    );
    return Map<String, dynamic>.from(surah);
  }
}

