/// أدوات النص العربي: مطابقة البحث الإملائي مع الرسم العثماني، ونص البسملة.
library;

const kHijriMonths = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الثاني',
  'جمادى الأولى', 'جمادى الثانية', 'رجب', 'شعبان',
  'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
];

// علامات عثمانية تقابل حروفاً في الإملاء الحديث: ألف خنجرية، واو صغيرة، ياء صغيرة
const _smallLetters = '\u0670\u06E5\u06E6\u06E7';

final _ignored = RegExp(
    '[\u0610-\u061A\u0640\u064B-\u065F\u06D6-\u06E4\u06E8-\u06ED\u08D3-\u08FF\u0621\uFEFF]');

String _foldChar(String c) => switch (c) {
      'أ' || 'إ' || 'آ' || 'ٱ' => 'ا',
      'ة' => 'ه',
      'ى' || 'ئ' => 'ي',
      'ؤ' => 'و',
      _ => c,
    };

/// نص مبسّط للبحث، مع خريطة تعيد كل حرف إلى موضعه في النص الأصلي.
class FoldedText {
  final String original;
  late final String folded;
  late final List<int> _map;

  FoldedText(this.original) {
    final out = StringBuffer();
    final map = <int>[];
    for (var i = 0; i < original.length; i++) {
      final c = original[i];
      if (_ignored.hasMatch(c)) continue;
      // علامات الوقف المنفصلة تترك فراغين متتاليين بعد حذفها
      if (c == ' ' && (map.isEmpty || original[map.last] == ' ')) continue;
      out.write(_foldChar(c));
      map.add(i);
    }
    folded = out.toString();
    _map = map;
  }

  bool contains(RegExp query) => query.hasMatch(folded);

  /// بداية ونهاية أول تطابق في النص الأصلي (مع التشكيل)، أو null.
  (int, int)? firstMatch(RegExp query) {
    final m = query.firstMatch(folded);
    if (m == null || m.end == m.start) return null;
    final end = m.end < _map.length ? _map[m.end] : original.length;
    return (_map[m.start], end);
  }
}

/// يحوّل كتابة المستخدم إلى نمط يطابق الرسم العثماني والإملائي معاً.
/// يعيد null إذا لم يبقَ في الاستعلام ما يُبحث عنه.
RegExp? arabicQuery(String input) {
  final q = input.trim().replaceAll(RegExp(r'\s+'), ' ');
  final parts = <String>[];
  for (var i = 0; i < q.length; i++) {
    final c = q[i];
    if (_ignored.hasMatch(c) || _smallLetters.contains(c)) continue;
    if (c == 'ئ') {
      parts.add('ي?');
    } else if (c == 'ؤ') {
      parts.add('و?');
    } else {
      final f = _foldChar(c);
      final next = i + 1 < q.length ? q[i + 1] : '';
      parts.add(switch (f) {
        // الصلاة ← الصلوٰة ، العالمين ← العٰلمين
        'ا' => '(?:ا|[وي]?\u0670)',
        'و' => '[و\u06E5]',
        'ي' => '[ي\u06E6\u06E7]',
        // الليل ← اليل
        'ل' when next == 'ل' => 'ل?',
        // "يا أيها" تُكتب متصلة في المصحف
        ' ' when parts.length >= 2 && _isYa(q, i) => ' ?',
        _ => RegExp.escape(f),
      });
    }
  }
  if (parts.every((p) => p.trim().isEmpty)) return null;
  return RegExp(parts.join('[$_smallLetters]*'));
}

bool _isYa(String q, int space) =>
    q.substring(0, space) == 'يا' || q.substring(0, space).endsWith(' يا');

/// يحذف البسملة المدمجة في أول آية من السورة، كلمةً كلمة لا بعدد الأحرف.
String stripBasmala(String text) {
  final words = text.trim().split(RegExp(r'\s+'));
  if (words.length <= 4) return text;
  final head = FoldedText(words.take(4).join(' '))
      .folded
      .replaceAll(RegExp('[$_smallLetters]'), '');
  return head == 'بسم الله الرحمن الرحيم' ? words.skip(4).join(' ') : text;
}

final _spaceBeforeWaqf = RegExp(' +(?=[\u06D6-\u06DC])');

/// للعرض فقط: يلصق علامة الوقف بالكلمة التي قبلها كما في المصحف المطبوع،
/// وإلا رسمها الخط فوق الفراغ متداخلة مع السطر السابق.
String attachWaqfMarks(String text) => text.replaceAll(_spaceBeforeWaqf, '');
