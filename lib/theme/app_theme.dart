import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// هوية دليلك: ألوان القاشاني الدمشقي — بترولي وفيروزي، ولمسة زعفران للضوء فقط.
const kPetrol = Color(0xFF0E3A46);
const kTurquoise = Color(0xFF12807F);
const kSaffron = Color(0xFFE3A13A);

/// خطوط التطبيق: عناوين كوفية، نص واجهة، نص مشكول، ونص المصحف.
const kDisplayFont = 'ReemKufi';
const kTextFont = 'PlexArabic';
const kNaskhFont = 'Amiri';
const kQuranFont = 'AmiriQuran';

@immutable
class Palette extends ThemeExtension<Palette> {
  final Color bg, surface, tint, line, ink, muted, primary, accent;
  const Palette({
    required this.bg,
    required this.surface,
    required this.tint,
    required this.line,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.accent,
  });

  static const light = Palette(
    bg: Color(0xFFF2F6F5),
    surface: Color(0xFFFFFFFF),
    tint: Color(0xFFE2EFED),
    line: Color(0xFFD9E4E2),
    ink: Color(0xFF10262C),
    muted: Color(0xFF55696F),
    primary: Color(0xFF0F6E6E),
    accent: Color(0xFF9A6410),
  );
  static const dark = Palette(
    bg: Color(0xFF0A171B),
    surface: Color(0xFF12242A),
    tint: Color(0xFF17323A),
    line: Color(0xFF21383F),
    ink: Color(0xFFE8F0EF),
    muted: Color(0xFF93A9AE),
    primary: Color(0xFF5CC2BB),
    accent: Color(0xFFEBB45C),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      bg: c(bg, other.bg),
      surface: c(surface, other.surface),
      tint: c(tint, other.tint),
      line: c(line, other.line),
      ink: c(ink, other.ink),
      muted: c(muted, other.muted),
      primary: c(primary, other.primary),
      accent: c(accent, other.accent),
    );
  }
}

extension PaletteContext on BuildContext {
  Palette get palette => Theme.of(this).extension<Palette>()!;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final p = dark ? Palette.dark : Palette.light;
  final onPrimary = dark ? kPetrol : Colors.white;
  final scheme = ColorScheme.fromSeed(
    seedColor: kTurquoise,
    brightness: brightness,
  ).copyWith(
    primary: p.primary,
    onPrimary: onPrimary,
    secondary: p.accent,
    surface: p.surface,
    onSurface: p.ink,
    onSurfaceVariant: p.muted,
    outlineVariant: p.line,
  );
  final button = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  Color picked(Color on, Color off) => WidgetStateColor.resolveWith(
      (s) => s.contains(WidgetState.selected) ? on : off);
  const label = TextStyle(
      fontFamily: kTextFont, fontWeight: FontWeight.w600, fontSize: 15);
  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    extensions: [p],
    fontFamily: kTextFont,
    scaffoldBackgroundColor: p.bg,
    dividerTheme: DividerThemeData(color: p.line, space: 1, thickness: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: overlayFor(brightness),
      titleTextStyle: TextStyle(
          fontFamily: kDisplayFont, wordSpacing: 4, fontSize: 24, color: p.ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      indicatorColor: p.tint,
      height: 68,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: kTextFont,
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w400,
            color: s.contains(WidgetState.selected) ? p.primary : p.muted,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          size: 24,
          color: s.contains(WidgetState.selected) ? p.primary : p.muted)),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            minimumSize: const Size(64, 48), shape: button, textStyle: label)),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(64, 48),
            shape: button,
            textStyle: label,
            side: BorderSide(color: p.line))),
    textButtonTheme:
        TextButtonThemeData(style: TextButton.styleFrom(textStyle: label)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      hintStyle: TextStyle(color: p.muted),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.line)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.line)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle:
          TextStyle(fontFamily: kDisplayFont, wordSpacing: 4, fontSize: 21, color: p.ink),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      dialBackgroundColor: p.bg,
      hourMinuteColor: picked(p.tint, p.bg),
      hourMinuteTextColor: picked(p.primary, p.ink),
      dayPeriodColor: picked(p.tint, p.surface),
      dayPeriodTextColor: picked(p.primary, p.muted),
      dayPeriodBorderSide: BorderSide(color: p.line),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: kPetrol,
      contentTextStyle:
          const TextStyle(fontFamily: kTextFont, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

SystemUiOverlayStyle overlayFor(Brightness brightness) {
  final icons =
      brightness == Brightness.dark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: icons,
    statusBarBrightness: brightness,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: icons,
  );
}
