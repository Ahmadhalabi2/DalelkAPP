import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// الشريط العلوي المشترك بين الشاشات: زر قائمة (أو رجوع) وعنوان في الوسط.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Color backgroundColor;
  final bool showBack;
  final List<Widget> actions;

  const AppTopBar({
    super.key,
    required this.title,
    this.backgroundColor = Colors.transparent,
    this.showBack = false,
    this.actions = const [],
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: backgroundColor,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      leading: Builder(
        builder: (ctx) => TopBarButton(
          icon: showBack
              ? Icons.arrow_back_ios_new_rounded
              : Icons.menu_rounded,
          onPressed: () => showBack
              ? Navigator.pop(ctx)
              : Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Text(title,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [Shadow(color: Colors.black26, blurRadius: 8)],
          )),
      actions: [
        for (final a in actions)
          Padding(padding: const EdgeInsets.only(right: 12), child: a),
      ],
    );
  }
}

/// زر شفاف بخلفية مستديرة داخل الشريط العلوي.
class TopBarButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  const TopBarButton({super.key, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onPressed,
        icon: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      );
}
