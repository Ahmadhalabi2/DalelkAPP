import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFC5A059);
const _kAccentL    = Color(0xFFE8C87A);

class _Question {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  const _Question({required this.question, required this.options,
      required this.correctIndex, required this.explanation});
}

const List<_Question> _allQuestions = [
  _Question(question: 'كم عدد سور القرآن الكريم؟',
    options: ['112', '114', '116', '110'], correctIndex: 1,
    explanation: 'القرآن الكريم يحتوي على 114 سورة'),
  _Question(question: 'ما هي أطول سورة في القرآن الكريم؟',
    options: ['آل عمران', 'النساء', 'البقرة', 'المائدة'], correctIndex: 2,
    explanation: 'سورة البقرة أطول سورة بـ 286 آية'),
  _Question(question: 'كم عدد أركان الإسلام؟',
    options: ['4', '5', '6', '7'], correctIndex: 1,
    explanation: 'الشهادتان، الصلاة، الزكاة، الصوم، الحج'),
  _Question(question: 'في أي شهر أُنزل القرآن الكريم؟',
    options: ['رجب', 'شعبان', 'رمضان', 'محرم'], correctIndex: 2,
    explanation: '﴿شَهْرُ رَمَضَانَ الَّذِي أُنزِلَ فِيهِ الْقُرْآنُ﴾'),
  _Question(question: 'ما هو أقصر سورة في القرآن؟',
    options: ['الإخلاص', 'الكوثر', 'النصر', 'العصر'], correctIndex: 1,
    explanation: 'سورة الكوثر أقصر سورة بثلاث آيات'),
  _Question(question: 'كم عدد آيات سورة الفاتحة؟',
    options: ['5', '6', '7', '8'], correctIndex: 2,
    explanation: 'سورة الفاتحة 7 آيات وتُسمى السبع المثاني'),
  _Question(question: 'ما لقب النبي إبراهيم عليه السلام؟',
    options: ['كليم الله', 'خليل الله', 'روح الله', 'نجي الله'], correctIndex: 1,
    explanation: '﴿وَاتَّخَذَ اللَّهُ إِبْرَاهِيمَ خَلِيلًا﴾'),
  _Question(question: 'كم عدد الصلوات المفروضة في اليوم؟',
    options: ['3', '4', '5', '6'], correctIndex: 2,
    explanation: 'الفجر، الظهر، العصر، المغرب، العشاء'),
  _Question(question: 'ما هي السورة التي تعادل ثلث القرآن؟',
    options: ['الفاتحة', 'الكهف', 'الإخلاص', 'البقرة'], correctIndex: 2,
    explanation: 'قال ﷺ: "قل هو الله أحد تعدل ثلث القرآن"'),
  _Question(question: 'كم عدد أنبياء الله في القرآن؟',
    options: ['20', '25', '28', '30'], correctIndex: 1,
    explanation: 'ذُكر في القرآن الكريم 25 نبياً'),
  _Question(question: 'ما هي آية الكرسي؟',
    options: ['البقرة 255', 'البقرة 256', 'آل عمران 1', 'النساء 1'], correctIndex: 0,
    explanation: 'آية الكرسي هي البقرة 255 وهي أعظم آية'),
  _Question(question: 'من هو أول الأنبياء؟',
    options: ['نوح', 'إبراهيم', 'آدم', 'إدريس'], correctIndex: 2,
    explanation: 'آدم عليه السلام هو أول نبي ورسول'),
  _Question(question: 'في أي مدينة وُلد النبي محمد ﷺ؟',
    options: ['المدينة المنورة', 'الطائف', 'مكة المكرمة', 'القدس'], correctIndex: 2,
    explanation: 'وُلد النبي ﷺ في مكة المكرمة عام الفيل'),
  _Question(question: 'كم عدد أجزاء القرآن الكريم؟',
    options: ['25', '28', '30', '32'], correctIndex: 2,
    explanation: 'القرآن الكريم مقسّم إلى 30 جزءاً'),
  _Question(question: 'ما الاسم الآخر لسورة الفاتحة؟',
    options: ['أم الكتاب', 'السبع المثاني', 'الشافية', 'كل ما سبق'], correctIndex: 3,
    explanation: 'للفاتحة أسماء: أم الكتاب، السبع المثاني، الشافية'),
  _Question(question: 'من أوتي الحكمة وفصل الخطاب؟',
    options: ['سليمان', 'داود', 'موسى', 'يوسف'], correctIndex: 1,
    explanation: '﴿وَآتَيْنَاهُ الْحِكْمَةَ وَفَصْلَ الْخِطَابِ﴾'),
  _Question(question: 'ما هي الصلاة التي ليس لها قضاء؟',
    options: ['الفجر', 'الجمعة', 'العيد', 'الوتر'], correctIndex: 2,
    explanation: 'صلاة العيد لا قضاء لها عند جمهور العلماء'),
  _Question(question: 'كم سنة استغرق نزول القرآن؟',
    options: ['20 سنة', '23 سنة', '25 سنة', '30 سنة'], correctIndex: 1,
    explanation: 'نزل القرآن خلال 23 سنة على النبي ﷺ'),
  _Question(question: 'ما هو سيد الاستغفار؟',
    options: ['سبحان الله', 'الحمد لله', 'اللهم أنت ربي لا إله إلا أنت...', 'أستغفر الله'], correctIndex: 2,
    explanation: '"اللهم أنت ربي لا إله إلا أنت خلقتني وأنا عبدك..."'),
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
  int   _current   = 0;
  int?  _selected;
  bool  _answered  = false;
  int   _score     = 0;
  bool  _finished  = false;

  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<double>   _slideAnim;

  static const _scoreKey = 'quiz_total_score';
  static const _countKey = 'quiz_total_count';

  @override
  void initState() {
    super.initState();
    _questions = (List<_Question>.from(_allQuestions)..shuffle(Random())).take(10).toList();
    _fadeCtrl  = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 350));
    _fadeAnim  = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut)
        .drive(Tween(begin: 0.0, end: 1.0));
    _slideAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut)
        .drive(Tween(begin: 40.0, end: 0.0));
    _fadeCtrl.forward();
  }

  @override
  void dispose() { _fadeCtrl.dispose(); super.dispose(); }

  void _answer(int idx) {
    if (_answered) return;
    HapticFeedback.lightImpact();
    final correct = idx == _questions[_current].correctIndex;
    if (correct) HapticFeedback.mediumImpact();
    setState(() { _selected = idx; _answered = true; if (correct) _score++; });
  }

  Future<void> _next() async {
    if (_current < _questions.length - 1) {
      await _fadeCtrl.reverse();
      setState(() { _current++; _selected = null; _answered = false; });
      _fadeCtrl.forward();
    } else {
      _finishQuiz();
    }
  }

  Future<void> _finishQuiz() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_scoreKey, (prefs.getInt(_scoreKey) ?? 0) + _score);
    await prefs.setInt(_countKey,
        (prefs.getInt(_countKey) ?? 0) + _questions.length);
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
        extendBodyBehindAppBar: false,
        appBar: _buildAppBar(isDark),
        body: _finished
            ? _buildResult(isDark, size)
            : _buildQuiz(isDark, size),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: _kPrimary,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 18),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text('اختبار إسلامي',
          style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
              fontWeight: FontWeight.bold, color: Colors.white)),
      centerTitle: true,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  Widget _buildQuiz(bool isDark, Size size) {
    final q        = _questions[_current];
    final progress = (_current + 1) / _questions.length;

    return AnimatedBuilder(
      animation: _fadeAnim,
      builder: (_, __) => Opacity(
        opacity: _fadeAnim.value,
        child: Transform.translate(
          offset: Offset(0, _slideAnim.value),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(children: [
              // ── progress bar ──
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Column(children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: _kAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _kAccent.withOpacity(0.25)),
                        ),
                        child: Text('النقاط: $_score',
                            style: const TextStyle(color: _kAccent,
                                fontWeight: FontWeight.w800, fontSize: 13)),
                      ),
                      Text('سؤال ${_current + 1} / ${_questions.length}',
                          style: TextStyle(
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                            fontSize: 13, fontWeight: FontWeight.w600,
                          )),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                      valueColor: const AlwaysStoppedAnimation<Color>(_kAccent),
                    ),
                  ),
                ]),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                child: Column(children: [
                  // question card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_kPrimary, _kPrimaryMid],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(color: _kPrimary.withOpacity(0.3),
                            blurRadius: 20, offset: const Offset(0, 8)),
                      ],
                    ),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('سؤال ${_current + 1} من ${_questions.length}',
                            style: const TextStyle(
                                color: _kAccentL, fontSize: 12,
                                fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 16),
                      Text(q.question,
                          style: const TextStyle(fontFamily: 'Amiri',
                              fontSize: 20, color: Colors.white, height: 1.9),
                          textAlign: TextAlign.center),
                    ]),
                  ),

                  const SizedBox(height: 20),

                  // options
                  ...q.options.asMap().entries.map((e) =>
                      _buildOption(e.key, e.value, q, isDark)),

                  // explanation
                  if (_answered) ...[
                    const SizedBox(height: 14),
                    _buildExplanation(q, isDark),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _next,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: Text(
                          _current < _questions.length - 1
                              ? 'السؤال التالي  ←'
                              : 'عرض النتيجة',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildOption(int idx, String opt, _Question q, bool isDark) {
    final isCorrect  = idx == q.correctIndex;
    final isSelected = idx == _selected;

    Color cardColor; Color borderColor; Widget leading;

    if (_answered) {
      if (isCorrect) {
        cardColor   = Colors.green.withOpacity(isDark ? 0.15 : 0.08);
        borderColor = Colors.green;
        leading     = Container(
          width: 34, height: 34,
          decoration: const BoxDecoration(
              color: Colors.green, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 18),
        );
      } else if (isSelected) {
        cardColor   = Colors.red.withOpacity(isDark ? 0.15 : 0.08);
        borderColor = Colors.red;
        leading     = Container(
          width: 34, height: 34,
          decoration: const BoxDecoration(
              color: Colors.red, shape: BoxShape.circle),
          child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
        );
      } else {
        cardColor   = isDark ? const Color(0xFF1A1A1A) : Colors.white;
        borderColor = isDark ? Colors.grey[800]! : Colors.grey[200]!;
        leading     = _optionLabel(idx, isDark, false);
      }
    } else {
      cardColor   = isDark ? const Color(0xFF1A1A1A) : Colors.white;
      borderColor = isDark ? Colors.grey[800]! : Colors.grey[200]!;
      leading     = _optionLabel(idx, isDark, false);
    }

    return GestureDetector(
      onTap: () => _answer(idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.15 : 0.04),
              blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Row(children: [
          leading,
          const SizedBox(width: 14),
          Expanded(child: Text(opt, style: TextStyle(
              fontSize: 15,
              color: isDark ? Colors.white : const Color(0xFF1a1a1a)))),
        ]),
      ),
    );
  }

  Widget _optionLabel(int idx, bool isDark, bool isActive) {
    return Container(
      width: 34, height: 34,
      decoration: BoxDecoration(
        color: _kPrimary.withOpacity(isDark ? 0.2 : 0.08),
        shape: BoxShape.circle,
      ),
      child: Center(child: Text(String.fromCharCode(65 + idx),
          style: TextStyle(
              color: isDark ? Colors.grey[300] : _kPrimary,
              fontWeight: FontWeight.w800, fontSize: 14))),
    );
  }

  Widget _buildExplanation(_Question q, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kAccent.withOpacity(isDark ? 0.1 : 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kAccent.withOpacity(0.3), width: 1),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.lightbulb_outline_rounded, color: _kAccent, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(q.explanation, style: TextStyle(
            fontSize: 13, height: 1.6,
            color: isDark ? Colors.grey[300] : Colors.grey[700]))),
      ]),
    );
  }

  // ── Result screen ──
  Widget _buildResult(bool isDark, Size size) {
    final pct = (_score / _questions.length * 100).toInt();
    String msg; Color c;
    if (pct >= 80) {
      msg = 'ممتاز! 🌟'; c = Colors.green;
    } else if (pct >= 60) {
      msg = 'جيد جداً 👍'; c = Colors.orange;
    } else {
      msg = 'حاول مرة أخرى 💪'; c = Colors.red;
    }

    return Stack(children: [
      // top gradient
      Container(
        height: size.height * 0.5,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF0a2218), _kPrimary]
                : [_kPrimary, _kPrimaryMid],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(60),
            bottomRight: Radius.circular(60),
          ),
        ),
      ),
      SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                // score circle
                Container(
                  width: 150, height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [c.withOpacity(0.3), c.withOpacity(0.1)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: c, width: 3),
                    boxShadow: [
                      BoxShadow(color: c.withOpacity(0.3),
                          blurRadius: 30, spreadRadius: 4),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$pct%',
                          style: const TextStyle(color: Colors.white,
                              fontSize: 44, fontWeight: FontWeight.w900,
                              fontFamily: 'Cairo')),
                      Text('$_score / ${_questions.length}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 14)),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                Text(msg, style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.bold, color: c)),

                const SizedBox(height: 16),

                Text('أجبت صحيحاً على $_score من ${_questions.length} سؤال',
                    style: TextStyle(fontSize: 15, height: 1.6,
                        color: isDark ? Colors.grey[300] : Colors.grey[600])),

                const SizedBox(height: 36),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _questions = (List<_Question>.from(_allQuestions)..shuffle(Random()))
                            .take(10).toList();
                        _current  = 0; _selected = null;
                        _answered = false; _score = 0; _finished = false;
                      });
                      _fadeCtrl.forward(from: 0);
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('جولة جديدة',
                        style: TextStyle(fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ]);
  }
}
