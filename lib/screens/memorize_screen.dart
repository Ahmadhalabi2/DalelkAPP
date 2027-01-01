import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../services/quran_audio_service.dart';
import '../widgets/kit.dart';
import 'home_screen.dart' show QuranText;

/// الحفظ: مقطع من سورة، يُكرَّر بصوت القارئ، ويُخفى نصه ليختبر المستخدم نفسه.
class MemorizeScreen extends StatefulWidget {
  /// يبدأ المقطع من هنا بدل آخر مقطع محفوظ.
  final Ayah? start;
  const MemorizeScreen({super.key, this.start});
  @override
  State<MemorizeScreen> createState() => _MemorizeScreenState();
}

class _MemorizeScreenState extends State<MemorizeScreen> {
  static const _key = 'memorize_range';
  static const _timesKey = 'memorize_times';
  static const _times = [1, 3, 5, 10];

  final _audio = QuranAudioService();
  Quran? _quran;
  int _surah = 1, _from = 1, _to = 5, _repeat = 3;
  bool _loop = true, _hidden = false;
  final _revealed = <int>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    // بعد إغلاق الشاشة لا يبقى ما يوقف التكرار
    if (_audio.repeating) WidgetsBinding.instance.addPostFrameCallback((_) => _audio.stop());
    super.dispose();
  }

  Future<void> _load() async {
    final quran = await QuranApi.load();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final saved = prefs.getString(_key)?.split(':').map(int.tryParse).nonNulls.toList();
    setState(() {
      _quran = quran;
      _repeat = prefs.getInt(_timesKey) ?? _repeat;
      if (widget.start case final a?) {
        _surah = a.surahNumber;
        _from = a.numberInSurah;
        _to = (_from + 4).clamp(_from, _count);
      } else if (saved?.length == 3) {
        _surah = saved![0].clamp(1, 114);
        _from = saved[1].clamp(1, _count);
        _to = saved[2].clamp(_from, _count);
      }
    });
  }

  int get _count => _quran!.surahs[_surah - 1].ayahCount;

  Future<void> _change(VoidCallback change) async {
    if (_audio.repeating) _audio.stop();
    setState(() {
      change();
      _revealed.clear();
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, '$_surah:$_from:$_to');
    await prefs.setInt(_timesKey, _repeat);
  }

  void _pickSurah() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => FractionallySizedBox(
          heightFactor: .8,
          child: ListView.builder(
            itemExtent: 56,
            controller: ScrollController(
                initialScrollOffset: ((_surah - 3) * 56.0).clamp(0, double.infinity)),
            itemCount: 114,
            itemBuilder: (_, i) => ListTile(
              leading: StarNumber(i + 1, size: 38),
              title: Text(Ayah.getSurahName(i + 1)),
              trailing: i + 1 == _surah
                  ? Icon(Icons.check_rounded, color: ctx.palette.primary)
                  : Text(ayat(_quran!.surahs[i].ayahCount),
                      style: TextStyle(color: ctx.palette.muted)),
              onTap: () {
                Navigator.pop(ctx);
                _change(() {
                  _surah = i + 1;
                  _from = 1;
                  _to = _count.clamp(1, 5);
                });
              },
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final quran = _quran;
    return Scaffold(
      appBar: AppBar(title: const Text('حفظ القرآن')),
      body: quran == null
          ? const SizedBox.shrink()
          : CustomScrollView(slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(child: _controls(context)),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                sliver: SliverList.separated(
                  itemCount: _to - _from + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => Builder(
                      builder: (context) =>
                          _ayahCard(context, quran.ayah(_surah, _from + i))),
                ),
              ),
            ]),
    );
  }

  Widget _stepper(String label, int value, int min, int max, void Function(int) set) =>
      Expanded(
        child: Column(children: [
          Text(label, style: TextStyle(fontSize: 13, color: context.palette.muted)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                tooltip: '$label: أقل',
                onPressed: value > min ? () => _change(() => set(value - 1)) : null,
                icon: const Icon(Icons.remove_rounded)),
            SizedBox(
              width: 40,
              child: Text(ar(value),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ),
            IconButton(
                tooltip: '$label: أكثر',
                onPressed: value < max ? () => _change(() => set(value + 1)) : null,
                icon: const Icon(Icons.add_rounded)),
          ]),
        ]),
      );

  Widget _controls(BuildContext context) {
    final p = context.palette;
    final audio = context.watch<QuranAudioService>();
    final active = audio.repeating;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TileGroup(children: [
        RowTile(
            icon: Icons.menu_book_outlined,
            title: 'سورة ${Ayah.getSurahName(_surah)}',
            subtitle: ayat(_count),
            onTap: _pickSurah),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
          child: Row(children: [
            _stepper('من الآية', _from, 1, _count, (v) {
              _from = v;
              if (_to < v) _to = v;
            }),
            _stepper('إلى الآية', _to, _from, _count, (v) => _to = v),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('تكرار كل آية', style: TextStyle(fontSize: 15.5)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final n in _times)
                ChoiceChip(
                  label: Text(times(n)),
                  showCheckmark: false,
                  selected: _repeat == n,
                  onSelected: (_) => _change(() => _repeat = n),
                ),
            ]),
          ]),
        ),
        SwitchListTile(
          title: const Text('أعد المقطع حتى أوقفه'),
          value: _loop,
          onChanged: (v) => _change(() => _loop = v),
        ),
        SwitchListTile(
          title: const Text('أخفِ النص'),
          subtitle: Text('تظهر أول كلمة فقط. اضغط الآية لتراها كاملة.',
              style: TextStyle(fontSize: 13, color: p.muted)),
          value: _hidden,
          onChanged: (v) => setState(() {
            _hidden = v;
            _revealed.clear();
          }),
        ),
      ]),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: active
            ? audio.stop
            : () => audio.playRange(_surah, _from, _to, times: _repeat, loop: _loop),
        icon: Icon(active ? Icons.stop_rounded : Icons.play_arrow_rounded),
        label: Text(active
            ? (audio.isLoading ? 'يحمّل التلاوة… اضغط للإيقاف' : 'إيقاف')
            : 'ابدأ التكرار بصوت ${audio.reciter.nameAr}'),
      ),
      if (audio.error != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(audio.error!,
              textAlign: TextAlign.center,
              style: TextStyle(height: 1.6, color: p.accent)),
        ),
    ]);
  }

  Widget _ayahCard(BuildContext context, Ayah a) {
    final p = context.palette;
    final n = a.numberInSurah;
    final playing = context.select<QuranAudioService, bool>(
        (s) => s.repeating && s.currentSurah == _surah && s.currentAyah == n);
    final covered = _hidden && !_revealed.contains(n);
    return AppCard(
      color: playing ? p.tint : null,
      onTap: !_hidden
          ? null
          : () => setState(
              () => covered ? _revealed.add(n) : _revealed.remove(n)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StarNumber(n, size: 38, filled: playing),
        const SizedBox(width: 12),
        Expanded(
          child: covered
              ? Text('${a.displayText.split(' ').firstWhere((w) => w.length > 1)} …',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: kQuranFont, fontSize: 22, height: 2.1, color: p.muted))
              : QuranText(a),
        ),
      ]),
    );
  }
}
