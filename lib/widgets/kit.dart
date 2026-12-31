import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'brand.dart';

export '../theme/app_theme.dart';
export '../utils/arabic_format.dart';
export 'brand.dart';

/// بطاقة موحّدة: سطح وحدّ خفيف، بلا ظلال (الظلال الضبابية تُبطئ التمرير).
class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: color ?? p.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: color == null ? BorderSide(color: p.line) : BorderSide.none,
      ),
      child: InkWell(
          onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// نص في قسم القرآن أرقامه بخط أميري كالمصحف المطبوع،
/// لأن ٥ و١ في خط الواجهة تشبهان O وI اللاتينيتين.
class QuranDigits extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  const QuranDigits(this.text, {super.key, this.style, this.textAlign});

  static final _runs = RegExp('[٠-٩]+|[^٠-٩]+');

  @override
  Widget build(BuildContext context) {
    final size = style?.fontSize ?? DefaultTextStyle.of(context).style.fontSize ?? 14;
    final digits = TextStyle(
        fontFamily: kNaskhFont,
        fontSize: size * 1.3,
        height: 1,
        fontWeight: FontWeight.w400);
    return Text.rich(
      TextSpan(children: [
        for (final m in _runs.allMatches(text))
          TextSpan(
              text: m[0],
              style: m[0]!.startsWith(RegExp('[٠-٩]')) ? digits : null),
      ]),
      style: style,
      textAlign: textAlign,
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 26, 4, 10),
        child: Row(children: [
          Expanded(
            child: Text(text,
                style: TextStyle(
                    fontFamily: kDisplayFont, wordSpacing: 4,
                    fontSize: 20,
                    color: context.palette.ink)),
          ),
          ?trailing,
        ]),
      );
}

/// سطر قائمة داخل بطاقة: أيقونة وعنوان ووصف اختياري.
class RowTile extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  const RowTile({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: icon == null ? null : Icon(icon, color: p.primary),
      title: Text(title, style: TextStyle(fontSize: 15.5, color: p.ink)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!,
              style: TextStyle(fontSize: 13, height: 1.5, color: p.muted)),
      trailing: trailing ??
          (onTap == null
              ? null
              : Icon(Icons.chevron_right, color: p.muted, size: 20)),
    );
  }
}

/// مجموعة أسطر بفواصل داخل بطاقة واحدة.
class TileGroup extends StatelessWidget {
  final List<Widget> children;
  const TileGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            c,
          ],
        ]),
      );
}

class MessageView extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const MessageView(
      {super.key, required this.icon, required this.text, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 44, color: p.muted),
          const SizedBox(height: 14),
          Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15.5, height: 1.7, color: p.muted)),
          if (action != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(action!)),
          ],
        ]),
      ),
    );
  }
}

/// لوحة بترولية بنقش القاشاني، لرأس الشاشات والبطاقات المميزة.
class TilePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool lanterns;
  const TilePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.radius = 22,
    this.lanterns = false,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: ColoredBox(
          color: kPetrol,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: TilePattern(Colors.white.withValues(alpha: .06)),
              foregroundPainter: lanterns ? const Lanterns() : null,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      );
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(text), duration: const Duration(milliseconds: 2200)));

Future<bool> confirm(BuildContext context,
    {required String title, required String body, required String action}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body, style: const TextStyle(height: 1.7)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
      ],
    ),
  );
  return ok ?? false;
}

const kPagePadding = EdgeInsets.fromLTRB(16, 8, 16, 32);
