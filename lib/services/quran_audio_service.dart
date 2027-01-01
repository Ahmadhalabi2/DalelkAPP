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
  List<int> _queue = const []; // الآيات بترتيب تشغيلها، وقد تتكرر
  bool _loop = false;
  bool _repeating = false;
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
  /// تكرار الحفظ هو ما يعمل الآن، لا تلاوة المصحف.
  bool get repeating => _repeating && _currentSurah != 0;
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
      if (idx == null || idx >= _queue.length) return;
      _currentAyah = _queue[idx];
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
  Future<UriAudioSource> _source(int surah, int ayah) async {
    if (!kIsWeb) {
      final f = await RecitationFiles.instance.file(_reciter.subfolder, surah, ayah);
      if (await f.exists()) return AudioSource.file(f.path);
    }
    return AudioSource.uri(Uri.parse('https://everyayah.com/data/'
        '${_reciter.subfolder}/${RecitationFiles.fileName(surah, ayah)}'));
  }

  /// تشغيل سورة كاملة ابتداءً من آية محددة
  Future<void> playSurah(int surah, int ayahCount, {int startAyah = 1}) =>
      _playQueue(surah, [for (var a = startAyah; a <= ayahCount; a++) a]);

  /// للحفظ: كل آية [times] مرات، ثم يُعاد المقطع كله إن كان [loop].
  Future<void> playRange(int surah, int from, int to,
          {required int times, bool loop = false}) =>
      _playQueue(surah, [
        for (var a = from; a <= to; a++)
          for (var i = 0; i < times; i++) a,
      ], loop: loop, repeating: true);

  Future<void> _playQueue(int surah, List<int> ayat,
      {bool loop = false, bool repeating = false, int startIndex = 0}) async {
    try {
      _error     = null;
      _isLoading = true;
      _queue     = const []; // تجاهل مؤشر القائمة القديمة أثناء التبديل
      _currentSurah = 0;
      await _player.stop();

      _repeating    = repeating;
      _currentSurah = surah;
      _currentAyah  = ayat[startIndex];
      notifyListeners();

      final sources = {for (final a in ayat.toSet()) a: await _source(surah, a)};
      await _player.setLoopMode(loop ? LoopMode.all : LoopMode.off);
      await _player.setAudioSources([for (final a in ayat) _copy(sources[a]!)],
          initialIndex: startIndex);
      _queue = ayat;
      _loop  = loop;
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

  /// المشغّل يرفض تكرار الكائن نفسه في القائمة.
  static AudioSource _copy(UriAudioSource s) => AudioSource.uri(s.uri);

  Future<void> pause()  async => await _player.pause();
  Future<void> resume() async => await _player.play();
  Future<void> stop()   async {
    _currentSurah   = 0;
    _currentAyah    = 0;
    _queue          = const [];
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
    if (_queue.isNotEmpty) {
      await _playQueue(_currentSurah, _queue,
          loop: _loop, repeating: _repeating, startIndex: _player.currentIndex ?? 0);
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
