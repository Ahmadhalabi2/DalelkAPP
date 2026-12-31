import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'recitation_files.dart';

/// قائمة القراء المتاحين من everyayah.com
class QuranReciter {
  final String id;
  final String nameAr;
  final String subfolder; // اسم المجلد في everyayah.com

  const QuranReciter({
    required this.id,
    required this.nameAr,
    required this.subfolder,
  });
}

const List<QuranReciter> kReciters = [
  QuranReciter(id: 'husary',      nameAr: 'محمود خليل الحصري',       subfolder: 'Husary_64kbps'),
  QuranReciter(id: 'mishary',     nameAr: 'مشاري راشد العفاسي',  subfolder: 'Alafasy_64kbps'),
  QuranReciter(id: 'sudais',      nameAr: 'عبد الرحمن السديس',        subfolder: 'Abdurrahmaan_As-Sudais_192kbps'),
  QuranReciter(id: 'ghamdi',      nameAr: 'سعد الغامدي',        subfolder: 'Ghamadi_40kbps'),
  QuranReciter(id: 'minshawi',    nameAr: 'محمد صديق المنشاوي',      subfolder: 'Minshawy_Murattal_128kbps'),
  QuranReciter(id: 'ajamy',       nameAr: 'أحمد العجمي',         subfolder: 'ahmed_ibn_ali_al_ajamy_128kbps'),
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
  int _surahAyahCount = 0; // 0 = لا توجد سورة في قائمة التشغيل
  int _playlistStart  = 1;
  QuranReciter _reciter = kReciters[1]; // مشاري افتراضياً
  double _speed = 1.0;
  Duration _duration  = Duration.zero;
  String? _error;

  // Getters
  bool get isPlaying  => _isPlaying;
  bool get isLoading  => _isLoading;
  int  get currentSurah => _currentSurah;
  int  get currentAyah  => _currentAyah;
  QuranReciter get reciter => _reciter;
  double get speed        => _speed;
  Duration get duration   => _duration;
  String?  get error      => _error;
  AudioPlayer get player  => _player;

  void init() {
    _player.playerStateStream.listen((state) {
      final completed = state.processingState == ProcessingState.completed;
      if (completed && _currentSurah != 0) {
        stop();
        return;
      }
      _isPlaying = state.playing && !completed;
      _isLoading = state.processingState == ProcessingState.loading ||
                   state.processingState == ProcessingState.buffering;
      notifyListeners();
    });

    // رقم الآية أثناء تشغيل السورة
    _player.currentIndexStream.listen((idx) {
      if (idx == null || _surahAyahCount == 0) return;
      _currentAyah = _playlistStart + idx;
      notifyListeners();
    });

    _player.durationStream.listen((dur) {
      _duration = dur ?? Duration.zero;
      notifyListeners();
    });

    _player.playbackEventStream.listen((_) {}, onError: (e, _) {
      _error = 'انقطع التشغيل. تأكد من الإنترنت.';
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
  /// الملف المنزّل إن وُجد، وإلا البث من everyayah.com.
  Future<AudioSource> _source(int surah, int ayah) async {
    if (!kIsWeb) {
      final f = await RecitationFiles.instance.file(_reciter.subfolder, surah, ayah);
      if (await f.exists()) return AudioSource.file(f.path);
    }
    return AudioSource.uri(Uri.parse('https://everyayah.com/data/'
        '${_reciter.subfolder}/${RecitationFiles.fileName(surah, ayah)}'));
  }

  /// تشغيل سورة كاملة ابتداءً من آية محددة
  Future<void> playSurah(int surah, int ayahCount, {int startAyah = 1}) async {
    try {
      _error     = null;
      _isLoading = true;
      _surahAyahCount = 0; // تجاهل مؤشر القائمة القديمة أثناء التبديل
      _currentSurah   = 0;
      await _player.stop();

      _currentSurah = surah;
      _currentAyah  = startAyah;
      notifyListeners();

      await _player.setAudioSources([
        for (var a = startAyah; a <= ayahCount; a++)
          await _source(surah, a),
      ]);
      _playlistStart  = startAyah;
      _surahAyahCount = ayahCount;
      await _player.setSpeed(_speed);
      // play() لا تكتمل إلا بانتهاء التلاوة، فلا ننتظرها
      unawaited(_player.play());
    } catch (e) {
      _error     = 'تعذّر التشغيل. تأكد من الإنترنت، أو نزّل السورة لتسمعها بدونه.';
      _isLoading = false;
      _currentSurah = 0;
      notifyListeners();
      debugPrint('Surah audio error: $e');
    }
  }

  Future<void> pause()  async => await _player.pause();
  Future<void> resume() async => await _player.play();
  Future<void> stop()   async {
    _currentSurah   = 0;
    _currentAyah    = 0;
    _surahAyahCount = 0;
    await _player.stop();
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
    if (_surahAyahCount > 0) {
      await playSurah(_currentSurah, _surahAyahCount, startAyah: _currentAyah);
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
