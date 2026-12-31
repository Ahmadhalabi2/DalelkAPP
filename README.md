<div dir="rtl">

# دليلك

المصحف والمواقيت والقبلة والأذكار، على جهازك وبدون إنترنت. مبني بـ Flutter لأندرويد.

| | |
|---|---|
| **المصحف** | ٦٠٤ صفحات بخط Amiri Quran يملأ الشاشة تلقائياً، بحث في الآيات، علامة، ألوان ورقة نهارية ودافئة وليلية |
| **التلاوة** | ستة قراء، بثّ أو تنزيل السورة للاستماع بلا إنترنت |
| **الصلاة** | تُحسب على الجهاز، مع اختيار المدينة يدوياً أو من الموقع، وجدول الشهر |
| **التنبيهات** | محلية بالكامل: الصلوات لأربعة عشر يوماً، السحور، ليالي الوتر، العيد، الأذكار، سورة الكهف |
| **رمضان والعيد** | عدّ تنازلي، إمساكية، متابعة الصيام، تكبيرات وبطاقات تهنئة |
| **أيضاً** | القبلة، المسبحة، أسماء الله الحسنى، الأدعية، التقويم الهجري، متابعة الختمة، اختبار |

## التشغيل

```bash
flutter pub get
flutter run
flutter test
```

يتطلب Flutter 3.32 أو أحدث، وJava 17، وNDK `28.2.13676358`.

## البناء للنشر

يحتاج `android/key.properties` وملف المفتاح (غير مرفوعين).

```bash
flutter build appbundle --obfuscate --split-debug-info=build/symbols
```

احتفظ بمجلد `build/symbols` مع كل إصدار، فبدونه لا تُقرأ تقارير الأعطال.

## نسخة المتصفح

**[جرّب التطبيق](https://ahmadhalabi2.github.io/DalelkAPP/)**. للعرض فقط: التنبيهات والبوصلة وتنزيل التلاوة تعمل في تطبيق أندرويد.

تُنشر من فرع `gh-pages` بمحتوى `build/web` الناتج عن:

```bash
flutter build web --release --base-href /DalelkAPP/ --no-web-resources-cdn
```

## البنية

```
lib/data       النصوص الثابتة والمدن
lib/services   المصحف والمواقيت والتنبيهات والتلاوة
lib/screens    الشاشات
lib/theme      الألوان والخطوط
lib/utils      الأرقام والتواريخ والبحث العربي
lib/widgets    العناصر المشتركة والشعار
tool/icon      يولّد كل الأيقونات من الشعار:  python tool/icon/build.py
tool/quran     يولّد ملف المصحف المضغوط من المصدر:  python tool/quran/build.py
```

## Firebase

لم يعد التطبيق يستخدمه. إن كانت الدالة القديمة `broadcast` ما تزال منشورة فاحذفها:

```bash
firebase functions:delete broadcast --project dalelk-26b1a
```

## الخطوط

Amiri وAmiri Quran وReem Kufi وIBM Plex Sans Arabic، كلها برخصة OFL (النصوص في `assets/fonts/`).

</div>
