import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/quiz_questions.dart';
import '../widgets/kit.dart';

class IslamicQuizScreen extends StatefulWidget {
  const IslamicQuizScreen({super.key});
  @override
  State<IslamicQuizScreen> createState() => _IslamicQuizScreenState();
}

class _IslamicQuizScreenState extends State<IslamicQuizScreen> {
  static const _length = 10;
  late List<Question> _questions;
  int _current = 0, _score = 0;
  int? _selected;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _questions = ([...kQuestions]..shuffle()).take(_length).toList();
    _current = 0;
    _score = 0;
    _selected = null;
  }

  void _answer(int i) {
    if (_selected != null) return;
    final right = i == _questions[_current].correctIndex;
    right ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    setState(() {
      _selected = i;
      if (right) _score++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (_current == _questions.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('اختبر معلوماتك')),
        body: MessageView(
          icon: _score >= 7 ? Icons.emoji_events_outlined : Icons.menu_book_outlined,
          text: 'أجبت عن ${ar(_score)} من ${ar(_questions.length)}.',
          action: 'اختبار جديد',
          onAction: () => setState(_start),
        ),
      );
    }
    final q = _questions[_current];
    return Scaffold(
      appBar: AppBar(title: const Text('اختبر معلوماتك')),
      body: ListView(padding: kPagePadding, children: [
        LinearProgressIndicator(
            value: (_current + 1) / _questions.length,
            borderRadius: BorderRadius.circular(4),
            minHeight: 6,
            color: p.primary,
            backgroundColor: p.tint),
        const SizedBox(height: 8),
        Text('السؤال ${ar(_current + 1)} من ${ar(_questions.length)}',
            style: TextStyle(color: p.muted)),
        const SizedBox(height: 18),
        Text(ar(q.question),
            style: TextStyle(
                fontFamily: kDisplayFont, wordSpacing: 4, fontSize: 25, height: 1.6, color: p.ink)),
        const SizedBox(height: 18),
        for (final (i, option) in q.options.indexed) ...[
          () {
            final reveal = _selected != null;
            final right = reveal && i == q.correctIndex;
            final wrong = reveal && i == _selected && !right;
            return AppCard(
              onTap: reveal ? null : () => _answer(i),
              color: right ? p.tint : null,
              child: Row(children: [
                Expanded(
                    child: Text(ar(option),
                        style: TextStyle(fontSize: 16.5, color: p.ink))),
                if (right) Icon(Icons.check_circle_rounded, color: p.primary),
                if (wrong) Icon(Icons.cancel_outlined, color: p.accent),
              ]),
            );
          }(),
          const SizedBox(height: 10),
        ],
        if (_selected != null) ...[
          const SizedBox(height: 8),
          Text(ar(q.explanation),
              style: TextStyle(fontSize: 15.5, height: 1.8, color: p.ink)),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => setState(() {
              _current++;
              _selected = null;
            }),
            child: Text(
                _current + 1 == _questions.length ? 'النتيجة' : 'السؤال التالي'),
          ),
        ],
      ]),
    );
  }
}
