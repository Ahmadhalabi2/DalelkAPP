import 'package:flutter/material.dart';
import '../models/models.dart';
import '../screens/home_screen.dart' show QuranText;
import '../services/quran_api.dart';
import '../services/share_service.dart';
import '../services/tafsir.dart';
import 'kit.dart';

Future<void> showTafsir(BuildContext context, Quran quran, Ayah ayah) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
          heightFactor: .8, child: _TafsirSheet(quran, ayah)),
    );

class _TafsirSheet extends StatefulWidget {
  final Quran quran;
  final Ayah start;
  const _TafsirSheet(this.quran, this.start);
  @override
  State<_TafsirSheet> createState() => _TafsirSheetState();
}

class _TafsirSheetState extends State<_TafsirSheet> {
  late Ayah _ayah = widget.start;
  String? _text;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ayah = _ayah;
    try {
      final text = await Tafsir.of(widget.quran, ayah);
      if (mounted && ayah == _ayah) setState(() => _text = text);
    } catch (e) {
      debugPrint('Tafsir failed: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  void _go(int number) {
    setState(() => _ayah = widget.quran.ayah(_ayah.surahNumber, number));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final n = _ayah.numberInSurah;
    final count = widget.quran.surahs[_ayah.surahNumber - 1].ayahCount;
    return SafeArea(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(children: [
            IconButton(
                tooltip: 'الآية السابقة',
                onPressed: n > 1 ? () => _go(n - 1) : null,
                icon: const Icon(Icons.chevron_left)),
            Expanded(
              child: Text('${_ayah.surahName}، الآية ${ar(n)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: kDisplayFont, wordSpacing: 4,
                      fontSize: 20, color: p.ink)),
            ),
            IconButton(
                tooltip: 'الآية التالية',
                onPressed: n < count ? () => _go(n + 1) : null,
                icon: const Icon(Icons.chevron_right)),
          ]),
        ),
        Expanded(
          child: ListView(
              key: ValueKey(n), // كل آية تبدأ من أعلى
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                QuranText(_ayah),
                const Divider(height: 32),
                if (_failed)
                  Text('تعذّر فتح التفسير.', style: TextStyle(color: p.accent))
                else
                  Text(_text ?? '',
                      style: TextStyle(fontSize: 17, height: 2, color: p.ink)),
                const SizedBox(height: 20),
                Text(ar(Tafsir.credit),
                    style: TextStyle(fontSize: 12, height: 1.7, color: p.muted)),
              ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _text == null
                  ? null
                  : () => shareText(
                      '${ayahAsText(_ayah)}\n\n$_text\n\n${Tafsir.credit}'),
              icon: const Icon(Icons.ios_share_rounded, size: 20),
              label: const Text('مشاركة الآية وتفسيرها'),
            ),
          ),
        ),
      ]),
    );
  }
}
