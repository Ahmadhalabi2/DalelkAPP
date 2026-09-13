import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kPrimary = Color(0xFF1b4332);
const _kAccent  = Color(0xFFC5A059);

class _Question {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const _Question({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

const List<_Question> _allQuestions = [
  _Question(question: 'كم عدد سور القرآن الكريم؟',
    options: ['112', '114', '116', '110'], correctIndex: 1,
    explanation: 'يحتوي القرآن الكريم على 114 سورة'),
  _Question(question: 'ما هي أطول سورة في القرآن الكريم؟',
    options: ['آل عمران', 'النساء', 'البقرة', 'المائدة'], correctIndex: 2,
    explanation: 'سورة البقرة هي أطول سورة في القرآن بـ 286 آية'),
  _Question(question: 'كم عدد أركان الإسلام؟',
    options: ['4', '5', '6', '7'], correctIndex: 1,
    explanation: 'أركان الإسلام خمسة: الشهادتان، الصلاة، الزكاة، الصوم، الحج'),
  _Question(question: 'في أي شهر أُنزل القرآن الكريم؟',
    options: ['رجب', 'شعبان', 'رمضان', 'محرم'], correctIndex: 2,
    explanation: 'قال تعالى: ﴿شَهْرُ رَمَضَانَ الَّذِي أُنزِلَ فِيهِ الْقُرْآنُ﴾'),
  _Question(question: 'ما هو أقصر سورة في القرآن؟',
    options: ['الإخلاص', 'الكوثر', 'النصر', 'العصر'], correctIndex: 1,
    explanation: 'سورة الكوثر أقصر سورة بثلاث آيات'),
  _Question(question: 'كم عدد آيات سورة الفاتحة؟',
    options: ['5', '6', '7', '8'], correctIndex: 2,
    explanation: 'سورة الفاتحة تحتوي على 7 آيات وتُسمى السبع المثاني'),
  _Question(question: 'ما لقب النبي إبراهيم عليه السلام؟',
    options: ['كليم الله', 'خليل الله', 'روح الله', 'نجي الله'], correctIndex: 1,
    explanation: 'سمّى الله إبراهيم خليله: ﴿وَاتَّخَذَ اللَّهُ إِبْرَاهِيمَ خَلِيلًا﴾'),
  _Question(question: 'كم عدد الصلوات المفروضة في اليوم؟',
    options: ['3', '4', '5', '6'], correctIndex: 2,
    explanation: 'الصلوات الخمس: الفجر، الظهر، العصر، المغرب، العشاء'),
  _Question(question: 'ما هي السورة التي تعادل ثلث القرآن؟',
    options: ['الفاتحة', 'الكهف', 'الإخلاص', 'البقرة'], correctIndex: 2,
    explanation: 'قال النبي ﷺ: "قل هو الله أحد تعدل ثلث القرآن"'),
  _Question(question: 'كم عدد أنبياء الله المذكورين في القرآن؟',
    options: ['20', '25', '28', '30'], correctIndex: 1,
    explanation: 'ذُكر في القرآن الكريم 25 نبياً'),
  _Question(question: 'ما هي آية الكرسي؟',
    options: ['البقرة 255', 'البقرة 256', 'آل عمران 1', 'النساء 1'], correctIndex: 0,
    explanation: 'آية الكرسي هي الآية 255 من سورة البقرة وهي أعظم آية في القرآن'),
  _Question(question: 'من هو أول الأنبياء؟',
    options: ['نوح', 'إبراهيم', 'آدم', 'إدريس'], correctIndex: 2,
    explanation: 'آدم عليه السلام هو أول نبي ورسول'),
  _Question(question: 'في أي مدينة وُلد النبي محمد ﷺ؟',
    options: ['المدينة المنورة', 'الطائف', 'مكة المكرمة', 'القدس'], correctIndex: 2,
    explanation: 'وُلد النبي ﷺ في مكة المكرمة عام الفيل'),
  _Question(question: 'كم عدد أجزاء القرآن الكريم؟',
    options: ['25', '28', '30', '32'], correctIndex: 2,
    explanation: 'القرآن الكريم مقسّم إلى 30 جزءاً'),
  _Question(question: 'ما هو الاسم الآخر لسورة الفاتحة؟',
    options: ['أم الكتاب', 'السبع المثاني', 'الشافية', 'كل ما سبق'], correctIndex: 3,
    explanation: 'للفاتحة أسماء عديدة منها: أم الكتاب، السبع المثاني، الشافية'),
  _Question(question: 'من أوتي الحكمة وفصل الخطاب؟',
    options: ['سليمان', 'داود', 'موسى', 'يوسف'], correctIndex: 1,
    explanation: 'قال تعالى عن داود: ﴿وَآتَيْنَاهُ الْحِكْمَةَ وَفَصْلَ الْخِطَابِ﴾'),
  _Question(question: 'ما هي الصلاة التي ليس لها قضاء؟',
    options: ['الفجر', 'الجمعة', 'العيد', 'الوتر'], correctIndex: 2,
    explanation: 'صلاة العيد لا قضاء لها عند جمهور العلماء'),
  _Question(question: 'كم سنة استغرق نزول القرآن؟',
    options: ['20 سنة', '23 سنة', '25 سنة', '30 سنة'], correctIndex: 1,
    explanation: 'نزل القرآن خلال 23 سنة على النبي ﷺ'),
  _Question(question: 'ما هو سيد الاستغفار؟',
    options: ['سبحان الله', 'الحمد لله', 'اللهم أنت ربي لا إله إلا أنت...', 'أستغفر الله'], correctIndex: 2,
    explanation: 'سيد الاستغفار: "اللهم أنت ربي لا إله إلا أنت خلقتني وأنا عبدك..."'),
  _Question(question: 'كم ركعة في صلاة الفجر؟',
    options: ['2', '3', '4', '5'], correctIndex: 0,
    explanation: 'صلاة الفجر ركعتان فريضة وركعتان سنة قبلها'),
];

class IslamicQuizScreen extends StatefulWidget {
  const IslamicQuizScreen({super.key});
  @override
  State<IslamicQuizScreen> createState() => _IslamicQuizScreenState();
}

class _IslamicQuizScreenState extends State<IslamicQuizScreen>
    with SingleTickerProviderStateMixin {
  late List<_Question> _questions;
  int    _current       = 0;
  int?   _selected;
  bool   _answered      = false;
  int    _score         = 0;
  int    _totalAnswered  = 0;
  bool   _finished      = false;
  late AnimationController _anim;
  late Animation<double>   _fadeAnim;

  static const _scoreKey = 'quiz_total_score';
  static const _countKey = 'quiz_total_count';

  @override
  void initState() {
    super.initState();
    _questions = List.from(_allQuestions)..shuffle(Random());
    _questions = _questions.take(10).toList();
    _anim = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 300));
    _fadeAnim = CurvedAnimation(parent: _anim, curve: Curves.easeIn)
        .drive(Tween(begin: 0.0, end: 1.0));
    _anim.forward();
  }

  @override
  void dispose() { _anim.dispose(); super.dispose(); }

  void _answer(int idx) {
    if (_answered) return;
    final correct = idx == _questions[_current].correctIndex;
    setState(() {
      _selected = idx;
      _answered = true;
      if (correct) _score++;
    });
  }

  Future<void> _next() async {
    if (_current < _questions.length - 1) {
      await _anim.reverse();
      setState(() {
        _current++;
        _selected = null;
        _answered = false;
      });
      _anim.forward();
    } else {
      _finishQuiz();
    }
  }

  Future<void> _finishQuiz() async {
    final prefs = await SharedPreferences.getInstance();
    final total = (prefs.getInt(_scoreKey) ?? 0) + _score;
    final count = (prefs.getInt(_countKey) ?? 0) + _questions.length;
    await prefs.setInt(_scoreKey, total);
    await prefs.setInt(_countKey, count);
    setState(() { _finished = true; _totalAnswered = count; });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('اختبار إسلامي',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: _kPrimary,
        elevation: 0,
      ),
      body: _finished ? _buildResult(isDark) : _buildQuiz(isDark),
    );
  }

  Widget _buildQuiz(bool isDark) {
    final q = _questions[_current];
    return FadeTransition(
      opacity: _fadeAnim,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          // التقدم
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('السؤال ${_current + 1} / ${_questions.length}',
                style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600],
                    fontSize: 14)),
            Text('النقاط: $_score',
                style: const TextStyle(
                    color: _kAccent, fontWeight: FontWeight.bold, fontSize: 14)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (_current + 1) / _questions.length,
              minHeight: 8,
              backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
              valueColor: const AlwaysStoppedAnimation<Color>(_kAccent),
            ),
          ),
          const SizedBox(height: 28),

          // بطاقة السؤال
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [_kPrimary, Color(0xFF2d6a4f)]),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: _kPrimary.withOpacity(0.3),
                  blurRadius: 15, offset: const Offset(0, 6))],
            ),
            child: Text(q.question,
                style: const TextStyle(
                    fontFamily: 'Amiri', fontSize: 20,
                    color: Colors.white, height: 1.8),
                textAlign: TextAlign.center),
          ),

          const SizedBox(height: 24),

          // الخيارات
          ...q.options.asMap().entries.map((e) {
            final idx  = e.key;
            final opt  = e.value;
            Color? bg;
            Color? border;

            if (_answered) {
              if (idx == q.correctIndex) {
                bg = Colors.green.withOpacity(0.15);
                border = Colors.green;
              } else if (idx == _selected) {
                bg = Colors.red.withOpacity(0.15);
                border = Colors.red;
              }
            }

            return GestureDetector(
              onTap: () => _answer(idx),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: bg ?? (isDark ? const Color(0xFF2A2A2A) : Colors.white),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: border ?? (isDark ? Colors.grey[700]! : Colors.grey[200]!),
                      width: border != null ? 2 : 1),
                  boxShadow: [BoxShadow(
                      color: Colors.black.withOpacity(0.05), blurRadius: 8)],
                ),
                child: Row(children: [
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: (_answered && idx == q.correctIndex)
                          ? Colors.green
                          : (_answered && idx == _selected && idx != q.correctIndex)
                              ? Colors.red
                              : _kPrimary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: _answered && idx == q.correctIndex
                          ? const Icon(Icons.check, color: Colors.white, size: 18)
                          : _answered && idx == _selected
                              ? const Icon(Icons.close, color: Colors.white, size: 18)
                              : Text(String.fromCharCode(65 + idx),
                                  style: const TextStyle(
                                      color: _kPrimary, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(opt,
                        style: TextStyle(
                            fontSize: 15,
                            color: isDark ? Colors.white : Colors.black87)),
                  ),
                ]),
              ),
            );
          }),

          // شرح الإجابة
          if (_answered) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _kAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kAccent.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline, color: _kAccent, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(q.explanation,
                      style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.grey[300] : Colors.grey[700])),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _next,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  _current < _questions.length - 1 ? 'السؤال التالي ←' : 'عرض النتيجة',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _buildResult(bool isDark) {
    final pct = (_score / _questions.length * 100).toInt();
    String msg;
    Color  c;
    if (pct >= 80) { msg = 'ممتاز! 🌟'; c = Colors.green; }
    else if (pct >= 60) { msg = 'جيد جداً 👍'; c = Colors.orange; }
    else { msg = 'حاول مرة أخرى 💪'; c = Colors.red; }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [_kPrimary, Color(0xFF2d6a4f)]),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: _kPrimary.withOpacity(0.4),
                  blurRadius: 25)],
            ),
            child: Text('$pct%',
                style: const TextStyle(
                    color: Colors.white, fontSize: 40,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 24),
          Text(msg, style: TextStyle(
              fontSize: 26, fontWeight: FontWeight.bold, color: c)),
          const SizedBox(height: 12),
          Text('أجبت صحيحاً على $_score من ${_questions.length} سؤال',
              style: TextStyle(
                  fontSize: 16,
                  color: isDark ? Colors.grey[300] : Colors.grey[700])),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _questions = List.from(_allQuestions)..shuffle(Random());
                _questions = _questions.take(10).toList();
                _current  = 0;
                _selected = null;
                _answered = false;
                _score    = 0;
                _finished = false;
              });
              _anim.forward(from: 0);
            },
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('جولة جديدة',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ]),
      ),
    );
  }
}
