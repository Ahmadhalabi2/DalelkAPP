/// كل الأرقام الظاهرة للمستخدم تمر من هنا، لتبقى عربية (٠-٩) في كل الشاشات.
library;

String ar(Object value) => value.toString().replaceAllMapped(
    RegExp('[0-9]'), (m) => String.fromCharCode(0x0660 + int.parse(m[0]!)));

const kWeekdays = [
  'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
];
const kGregorianMonths = [
  'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
  'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول',
];

/// ٥:٠٧ ص
String formatTime(DateTime t) => formatHm(t.hour, t.minute);

String formatHm(int hour, int minute) {
  final h = hour % 12 == 0 ? 12 : hour % 12;
  return ar('$h:${minute.toString().padLeft(2, '0')} ${hour < 12 ? 'ص' : 'م'}');
}

/// الوقت بلا ص/م، لخانات الجداول الضيقة.
String formatClock(DateTime t) =>
    formatTime(t).replaceAll(RegExp(' [صم]'), '');

String formatDate(DateTime d) =>
    '${ar(d.day)} ${kGregorianMonths[d.month - 1]} ${ar(d.year)}';

/// صيغة العدد العربية: يوم، يومان، ٣ أيام، ١١ يوماً، ١٠٠ يوم.
String countNoun(int n, String one, String two, String few, String many) {
  if (n == 1) return one;
  if (n == 2) return two;
  final r = n % 100;
  if (r >= 3 && r <= 10) return '${ar(n)} $few';
  if (r >= 11) return '${ar(n)} $many';
  return '${ar(n)} $one';
}

String days(int n) => countNoun(n, 'يوم', 'يومان', 'أيام', 'يوماً');

/// بعد حرف جر: «بعد يومين».
String inDays(int n) => n == 2 ? 'يومين' : days(n);
String ayat(int n) => countNoun(n, 'آية', 'آيتان', 'آيات', 'آية');
String times(int n) => countNoun(n, 'مرة', 'مرتان', 'مرات', 'مرة');

/// المدة المتبقية: «ساعتان و١٢ دقيقة».
String formatRemaining(Duration d, {bool genitive = false}) {
  final minutes = (d.inSeconds / 60).ceil();
  if (minutes <= 0) return 'الآن';
  final h = minutes ~/ 60, m = minutes % 60;
  return [
    if (h > 0) countNoun(h, 'ساعة', genitive ? 'ساعتين' : 'ساعتان', 'ساعات', 'ساعة'),
    if (m > 0) countNoun(m, 'دقيقة', genitive ? 'دقيقتين' : 'دقيقتان', 'دقائق', 'دقيقة'),
  ].join(' و');
}
