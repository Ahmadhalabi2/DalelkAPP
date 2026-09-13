import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// قائمة القراء المتاحين من everyayah.com
class QuranReciter {
  final String id;
  final String nameAr;
  final String nameEn;
  final String subfolder; // اسم المجلد في everyayah.com

  const QuranReciter({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.subfolder,
  });
}

const List<QuranReciter> kReciters = [
  QuranReciter(id: 'husary',      nameAr: 'محمود خليل الحصري',  nameEn: 'Al-Husary',       subfolder: 'Husary_64kbps'),
  QuranReciter(id: 'mishary',     nameAr: 'مشاري راشد العفاسي', nameEn: 'Mishary Alafasy',  subfolder: 'Alafasy_64kbps'),
  QuranReciter(id: 'sudais',      nameAr: 'عبد الرحمن السديس',  nameEn: 'Al-Sudais',        subfolder: 'Abdurrahmaan_As-Sudais_192kbps'),
  QuranReciter(id: 'ghamdi',      nameAr: 'سعد الغامدي',        nameEn: 'Al-Ghamdi',        subfolder: 'Ghamadi_40kbps'),
  QuranReciter(id: 'minshawi',    nameAr: 'محمد صديق المنشاوي', nameEn: 'Al-Minshawi',      subfolder: 'Minshawy_Murattal_128kbps'),
  QuranReciter(id: 'ajamy',       nameAr: 'أحمد العجمي',        nameEn: 'Al-Ajamy',         subfolder: 'Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah'),
];

class QuranAudioService extends ChangeNotifier {
  static final QuranAudioService _instance = QuranAudioService._internal();
  factory QuranAudioService() => _instance;
  QuranAudioService._internal();

  final AudioPlayer _player = AudioPlayer();

  // الحالة
  bool _isPlaying = false;
  bool _isLoading = false;
  int _currentSurah = 0;
  int _currentAyah  = 0;
  QuranReciter _reciter = kReciters[1]; // مشاري افتراضياً
  double _speed = 1.0;
  Duration _position = Duration.zero;
  Duration _duration  = Duration.zero;
  String? _error;

  // Getters
  bool get isPlaying  => _isPlaying;
  bool get isLoading  => _isLoading;
  int  get currentSurah => _currentSurah;
  int  get currentAyah  => _currentAyah;
  QuranReciter get reciter => _reciter;
  double get speed        => _speed;
  Duration get position   => _position;
  Duration get duration   => _duration;
  String?  get error      => _error;
  AudioPlayer get player  => _player;

  void init() {
    _player.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _isLoading = state.processingState == ProcessingState.loading ||
                   state.processingState == ProcessingState.buffering;
      notifyListeners();
    });

    _player.positionStream.listen((pos) {
      _position = pos;
      notifyListeners();
    });

    _player.durationStream.listen((dur) {
      _duration = dur ?? Duration.zero;
      notifyListeners();
    });

    _player.playbackEventStream.listen((_) {}, onError: (e, _) {
      _error = 'خطأ في التشغيل';
      _isLoading = false;
      notifyListeners();
    });

    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final rid = prefs.getString('reciter_id') ?? 'mishary';
    _reciter = kReciters.firstWhere((r) => r.id == rid, orElse: () => kReciters[1]);
    _speed   = prefs.getDouble('audio_speed') ?? 1.0;
    notifyListeners();
  }

  /// بناء رابط الصوت لآية محددة
  /// صيغة everyayah.com: https://everyayah.com/data/{subfolder}/{surah3digit}{ayah3digit}.mp3
  String _buildUrl(int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/${_reciter.subfolder}/$s$a.mp3';
  }

  /// تشغيل آية محددة
  Future<void> playAyah(int surah, int ayah) async {
    try {
      _error     = null;
      _isLoading = true;
      _currentSurah = surah;
      _currentAyah  = ayah;
      notifyListeners();

      await _player.stop();
      await _player.setAudioSource(
        AudioSource.uri(Uri.parse(_buildUrl(surah, ayah))),
      );
      await _player.setSpeed(_speed);
      await _player.play();
    } catch (e) {
      _error     = 'تعذّر تحميل الصوت';
      _isLoading = false;
      notifyListeners();
      debugPrint('Audio error: $e');
    }
  }

  /// تشغيل سورة كاملة (playlist)
  Future<void> playSurah(int surah, int ayahCount, {int startAyah = 1}) async {
    try {
      _error     = null;
      _isLoading = true;
      _currentSurah = surah;
      _currentAyah  = startAyah;
      notifyListeners();

      await _player.stop();

      final sources = List.generate(
        ayahCount - startAyah + 1,
        (i) => AudioSource.uri(
            Uri.parse(_buildUrl(surah, startAyah + i))),
      );

      await _player.setAudioSource(
        ConcatenatingAudioSource(children: sources),
      );
      await _player.setSpeed(_speed);
      await _player.play();

      // تحديث رقم الآية عند التنقل
      _player.currentIndexStream.listen((idx) {
        if (idx != null) {
          _currentAyah = startAyah + idx;
          notifyListeners();
        }
      });
    } catch (e) {
      _error     = 'تعذّر تحميل السورة';
      _isLoading = false;
      notifyListeners();
      debugPrint('Surah audio error: $e');
    }
  }

  Future<void> pause()  async => await _player.pause();
  Future<void> resume() async => await _player.play();
  Future<void> stop()   async {
    await _player.stop();
    _currentSurah = 0;
    _currentAyah  = 0;
    notifyListeners();
  }

  Future<void> seekTo(Duration pos) async => await _player.seek(pos);
  Future<void> next()     async => await _player.seekToNext();
  Future<void> previous() async => await _player.seekToPrevious();

  Future<void> setSpeed(double s) async {
    _speed = s;
    await _player.setSpeed(s);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('audio_speed', s);
    notifyListeners();
  }

  Future<void> setReciter(QuranReciter r) async {
    _reciter = r;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reciter_id', r.id);
    notifyListeners();
    if (_isPlaying) await playAyah(_currentSurah, _currentAyah);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
