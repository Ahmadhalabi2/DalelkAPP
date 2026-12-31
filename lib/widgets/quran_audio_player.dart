import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/quran_audio_service.dart';
import '../services/recitation_files.dart';
import 'kit.dart';

class QuranAudioPlayer extends StatefulWidget {
  final Ayah start;
  final int ayahCount;
  final bool autoPlay;
  const QuranAudioPlayer({
    super.key,
    required this.start,
    required this.ayahCount,
    this.autoPlay = false,
  });

  @override
  State<QuranAudioPlayer> createState() => _QuranAudioPlayerState();
}

class _QuranAudioPlayerState extends State<QuranAudioPlayer> {
  int get _surah => widget.start.surahNumber;

  @override
  void initState() {
    super.initState();
    if (widget.autoPlay) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _play());
    }
  }

  void _play() => context
      .read<QuranAudioService>()
      .playSurah(_surah, widget.ayahCount, startAyah: widget.start.numberInSurah);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final audio = context.watch<QuranAudioService>();
    final active = audio.currentSurah == _surah;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          QuranDigits(
              active && audio.currentAyah > 0
                  ? 'سورة ${widget.start.surahName}، الآية ${ar(audio.currentAyah)}'
                  : 'سورة ${widget.start.surahName}',
              style: TextStyle(
                  fontFamily: kDisplayFont, wordSpacing: 4, fontSize: 21, color: p.ink)),
          TextButton.icon(
            onPressed: () => _chooseReciter(context),
            icon: const Icon(Icons.record_voice_over_outlined, size: 18),
            label: Text(audio.reciter.nameAr),
          ),
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            TextButton(
              onPressed: () {
                const speeds = [0.75, 1.0, 1.25, 1.5];
                audio.setSpeed(
                    speeds[(speeds.indexOf(audio.speed) + 1) % speeds.length]);
              },
              child: Text(
                  '×${ar(audio.speed.toString().replaceAll(RegExp(r'\.0$'), '').replaceAll('.', '٫'))}'),
            ),
            IconButton(
                tooltip: 'الآية السابقة',
                iconSize: 32,
                onPressed: active ? audio.previous : null,
                icon: const Icon(Icons.skip_previous_rounded)),
            SizedBox.square(
              dimension: 64,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero, shape: const CircleBorder()),
                onPressed: audio.isLoading
                    ? null
                    : () => !active
                        ? _play()
                        : audio.isPlaying
                            ? audio.pause()
                            : audio.resume(),
                child: audio.isLoading
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Icon(
                        active && audio.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 36),
              ),
            ),
            IconButton(
                tooltip: 'الآية التالية',
                iconSize: 32,
                onPressed: active ? audio.next : null,
                icon: const Icon(Icons.skip_next_rounded)),
            IconButton(
                tooltip: 'إيقاف',
                iconSize: 28,
                onPressed: active ? audio.stop : null,
                icon: const Icon(Icons.stop_rounded)),
          ]),
          if (audio.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(audio.error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.6, color: p.accent)),
            ),
          const SizedBox(height: 10),
          const Divider(),
          if (!kIsWeb) _DownloadTile(audio.reciter.subfolder, _surah, widget.ayahCount),
        ]),
      ),
    );
  }

  void _chooseReciter(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        builder: (ctx) {
          final audio = ctx.watch<QuranAudioService>();
          return SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final r in kReciters)
                ListTile(
                  title: Text(r.nameAr),
                  trailing: audio.reciter.id == r.id
                      ? Icon(Icons.check_rounded, color: ctx.palette.primary)
                      : null,
                  onTap: () {
                    audio.setReciter(r);
                    Navigator.pop(ctx);
                  },
                ),
            ]),
          );
        },
      );
}

class _DownloadTile extends StatelessWidget {
  final String folder;
  final int surah, ayahCount;
  const _DownloadTile(this.folder, this.surah, this.ayahCount);

  @override
  Widget build(BuildContext context) {
    final files = RecitationFiles.instance;
    return ListenableBuilder(
      listenable: files,
      builder: (context, _) {
        if (files.active == (folder, surah)) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('ينزّل السورة… ٪${ar((files.progress * 100).round())}'),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(value: files.progress),
            ),
            trailing: IconButton(
                tooltip: 'إلغاء التنزيل',
                onPressed: files.cancel,
                icon: const Icon(Icons.close_rounded)),
          );
        }
        return FutureBuilder(
          future: files.has(folder, surah, ayahCount),
          builder: (context, snap) {
            final saved = snap.data ?? false;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                  saved ? Icons.download_done_rounded : Icons.download_rounded,
                  color: context.palette.primary),
              title: Text(saved ? 'السورة محفوظة على جهازك' : 'نزّل السورة'),
              subtitle: Text(
                  saved ? 'تسمعها بلا إنترنت. اضغط لحذفها.' : 'لتسمعها بلا إنترنت'),
              onTap: () => saved
                  ? files.delete(folder, surah, ayahCount)
                  : _download(context, files),
            );
          },
        );
      },
    );
  }

  Future<void> _download(BuildContext context, RecitationFiles files) async {
    final messenger = ScaffoldMessenger.of(context);
    if (files.active != null) {
      messenger.showSnackBar(
          const SnackBar(content: Text('انتظر انتهاء التنزيل الجاري')));
      return;
    }
    try {
      await files.download(folder, surah, ayahCount);
    } catch (e) {
      debugPrint('Download failed: $e');
      messenger.showSnackBar(const SnackBar(
          content: Text('توقف التنزيل. تأكد من الإنترنت وأعد المحاولة، سيكمل من حيث توقف.')));
    }
  }
}
