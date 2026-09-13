import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/quran_audio_service.dart';

const _kPrimary = Color(0xFF1b4332);
const _kAccent  = Color(0xFFC5A059);

/// مشغّل صوتي صغير يظهر كـ bottom sheet في شاشة القرآن
class QuranAudioPlayer extends StatelessWidget {
  final int surahNumber;
  final int ayahCount;
  final int currentAyah;

  const QuranAudioPlayer({
    super.key,
    required this.surahNumber,
    required this.ayahCount,
    required this.currentAyah,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: QuranAudioService(),
      child: _PlayerBody(
        surahNumber: surahNumber,
        ayahCount: ayahCount,
        currentAyah: currentAyah,
      ),
    );
  }
}

class _PlayerBody extends StatelessWidget {
  final int surahNumber;
  final int ayahCount;
  final int currentAyah;

  const _PlayerBody({
    required this.surahNumber,
    required this.ayahCount,
    required this.currentAyah,
  });

  @override
  Widget build(BuildContext context) {
    final audio  = context.watch<QuranAudioService>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg     = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: SafeArea(
        top: false,
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // مقبض
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.grey[600] : Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),

          // اسم السورة + القارئ
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                audio.currentSurah > 0
                    ? 'الآية ${audio.currentAyah}'
                    : 'اختر آية للتشغيل',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: isDark ? Colors.white : _kPrimary,
                ),
              ),
              // اختيار القارئ
              GestureDetector(
                onTap: () => _showReciterSheet(context, audio),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _kAccent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _kAccent.withOpacity(0.3)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.person, size: 14, color: _kAccent),
                    const SizedBox(width: 5),
                    Text(
                      audio.reciter.nameAr,
                      style: const TextStyle(
                          fontSize: 11, color: _kAccent,
                          fontWeight: FontWeight.w600),
                    ),
                    const Icon(Icons.arrow_drop_down,
                        size: 16, color: _kAccent),
                  ]),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // شريط التقدم
          StreamBuilder<Duration>(
            stream: audio.player.positionStream,
            builder: (_, snap) {
              final pos = snap.data ?? Duration.zero;
              final dur = audio.duration;
              final progress = dur.inMilliseconds > 0
                  ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
                  : 0.0;
              return Column(children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    trackHeight: 3,
                  ),
                  child: Slider(
                    value: progress,
                    activeColor: _kAccent,
                    inactiveColor: _kAccent.withOpacity(0.2),
                    onChanged: (v) {
                      final ms = (v * dur.inMilliseconds).toInt();
                      audio.seekTo(Duration(milliseconds: ms));
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(pos),
                          style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600])),
                      Text(_fmt(dur),
                          style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600])),
                    ],
                  ),
                ),
              ]);
            },
          ),

          const SizedBox(height: 6),

          // أزرار التحكم
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // سرعة التشغيل
              GestureDetector(
                onTap: () => _cycleSpeed(audio),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _kPrimary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '×${audio.speed.toStringAsFixed(1)}',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _kPrimary),
                  ),
                ),
              ),

              // السابق
              IconButton(
                onPressed: audio.isLoading ? null : () => audio.previous(),
                icon: const Icon(Icons.skip_previous_rounded, size: 30),
                color: _kPrimary,
              ),

              // تشغيل/إيقاف
              GestureDetector(
                onTap: () {
                  if (audio.isLoading) return;
                  if (audio.isPlaying) {
                    audio.pause();
                  } else if (audio.currentSurah == surahNumber) {
                    audio.resume();
                  } else {
                    audio.playSurah(surahNumber, ayahCount,
                        startAyah: currentAyah);
                  }
                },
                child: Container(
                  width: 58, height: 58,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [_kPrimary, Color(0xFF2d6a4f)]),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: _kPrimary.withOpacity(0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: audio.isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Icon(
                          audio.isPlaying &&
                                  audio.currentSurah == surahNumber
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                ),
              ),

              // التالي
              IconButton(
                onPressed: audio.isLoading ? null : () => audio.next(),
                icon: const Icon(Icons.skip_next_rounded, size: 30),
                color: _kPrimary,
              ),

              // إيقاف كامل
              IconButton(
                onPressed: audio.isPlaying ? () => audio.stop() : null,
                icon: const Icon(Icons.stop_rounded, size: 28),
                color: audio.isPlaying
                    ? Colors.red[400]
                    : Colors.grey[400],
              ),
            ],
          ),

          if (audio.error != null) ...[
            const SizedBox(height: 8),
            Text(
              audio.error!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
        ],
      ),  // Column
      ), // SafeArea
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _cycleSpeed(QuranAudioService audio) {
    const speeds = [0.75, 1.0, 1.25, 1.5];
    final idx = speeds.indexOf(audio.speed);
    audio.setSpeed(speeds[(idx + 1) % speeds.length]);
  }

  void _showReciterSheet(
      BuildContext context, QuranAudioService audio) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('اختر القارئ',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : _kPrimary)),
            const SizedBox(height: 14),
            ...kReciters.map((r) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _kPrimary.withOpacity(0.1),
                    child: Text(
                      r.nameAr[0],
                      style: const TextStyle(color: _kPrimary,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(r.nameAr,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87)),
                  trailing: audio.reciter.id == r.id
                      ? const Icon(Icons.check_circle,
                          color: _kAccent)
                      : null,
                  onTap: () {
                    audio.setReciter(r);
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }
}
