import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'quran_audio_service.dart';

enum AdhanMode {
  phone('إشعار بدون أذان'),
  takbeer('إشعار مع التكبيرات'),
  full('إشعار مع الأذان كاملاً');

  final String label;
  const AdhanMode(this.label);
}

enum AdhanVoice {
  azeez('عاقب عزيز'),
  javed('عاصم جاويد');

  final String label;
  const AdhanVoice(this.label);
}

/// صوت تنبيه الصلاة. الملفات في android/app/src/main/res/raw باسم [fileFor].
/// آيفون لا يقبل صوت تنبيه أطول من 30 ثانية، فالاختيار لأندرويد وحده.
@immutable
class AdhanSound {
  final AdhanMode mode;
  final AdhanVoice voice;
  const AdhanSound([this.mode = AdhanMode.phone, this.voice = AdhanVoice.azeez]);

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static const _modeKey = 'adhan_mode', _voiceKey = 'adhan_voice';
  static const _fajr = 'adhan_full_fajr';

  factory AdhanSound.read(SharedPreferences prefs) => AdhanSound(
        AdhanMode.values.asNameMap()[prefs.getString(_modeKey)] ?? AdhanMode.phone,
        AdhanVoice.values.asNameMap()[prefs.getString(_voiceKey)] ?? AdhanVoice.azeez,
      );

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, mode.name);
    await prefs.setString(_voiceKey, voice.name);
  }

  /// ملف الصوت لهذه الصلاة، أو null لنغمة الهاتف. أذان الفجر الكامل له تسجيله، ففيه التثويب.
  String? fileFor(String prayer) => switch (mode) {
        AdhanMode.phone => null,
        AdhanMode.takbeer => 'adhan_takbeer_${voice.name}',
        AdhanMode.full => prayer == 'الفجر' ? _fajr : 'adhan_full_${voice.name}',
      };

  static List<String> get allFiles => [
        for (final v in AdhanVoice.values) ...['adhan_takbeer_${v.name}', 'adhan_full_${v.name}'],
        _fajr,
      ];

  /// نسب التسجيلات، كما تطلب رخصها.
  static const credits = 'عاقب عزيز: Wikimedia Commons، ملكية عامة (CC Zero)\n'
      'عاصم جاويد: archive.org، ملكية عامة (CC Zero)\n'
      'أذان الفجر: بسيم عازمي، المركز الإسلامي في مالمو، عبر Wikimedia Commons، '
      'رخصة المشاع الإبداعي CC BY ٣.٠، مقتطع من التسجيل الأصلي ومعدّل الصوت';
}

/// سماع الصوت قبل اختياره.
class AdhanPreview {
  AudioPlayer? _player; // لا يُنشأ إلا عند أول استماع

  Future<void> play(String file) async {
    await QuranAudioService().pause();
    final player = _player ??= AudioPlayer();
    await player.setAudioSource(AudioSource.uri(
        Uri.parse('android.resource://com.dalelk.dalelk/raw/$file')));
    await player.play(); // تكتمل بانتهاء المقطع أو إيقافه
    await player.stop();
  }

  Future<void> stop() async => _player?.stop();
  void dispose() => _player?.dispose();
}
