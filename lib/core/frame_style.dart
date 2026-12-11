import 'package:flutter/material.dart';

ThemeData frameTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final accent = Color(dark ? 0xffd6b4ff : 0xff126792);
  final surface = Color(dark ? 0xff221c2c : 0xffffffff);
  final ink = Color(dark ? 0xfffaf5ff : 0xff132d40);
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
      .copyWith(
          primary: accent,
          onPrimary: surface,
          surface: surface,
          onSurface: ink);
  final buttons = ButtonStyle(
    animationDuration: const Duration(milliseconds: 140),
    minimumSize: const WidgetStatePropertyAll(Size(44, 48)),
    elevation: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? 0
            : states.contains(WidgetState.pressed)
                ? 1
                : 4),
    shadowColor: WidgetStatePropertyAll(ink.withOpacity(.36)),
    shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: AppBarTheme(backgroundColor: surface, foregroundColor: ink),
    filledButtonTheme: FilledButtonThemeData(style: buttons),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            buttons.copyWith(backgroundColor: WidgetStatePropertyAll(surface))),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
  );
}

class FrameBackdrop extends StatelessWidget {
  const FrameBackdrop({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
        color: Color(dark ? 0xff121018 : 0xfff5fbff),
        child: Stack(fit: StackFit.expand, children: [
          ExcludeSemantics(
              child: Opacity(
                  opacity: dark ? .14 : .115,
                  child: Image.asset(
                    'assets/design/pattern.png',
                    alignment: Alignment.topLeft,
                    fit: BoxFit.none,
                    scale: 2,
                    repeat: ImageRepeat.repeat,
                    color: dark ? const Color(0xffd4a6ff) : null,
                  ))),
          child,
        ]));
  }
}
