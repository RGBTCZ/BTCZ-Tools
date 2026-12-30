import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFF0B0F0E);
  static const card = Color(0xFF161B18);
  static const cardHi = Color(0xFF1F2621);
  static const accent = Color(0xFF3DDC97);
  static const accentDark = Color(0xFF2B9E6D);
  static const text = Color(0xFFE8E8E8);
  static const muted = Color(0xFF9AA0A6);
  static const ok = Color(0xFF3DDC97);
  static const err = Color(0xFFFF6B6B);
  static const warn = Color(0xFFF4C430);
  static const info = Color(0xFF7EC8E3);
  static const mine = Color(0xFFFFD166);
  static const border = Color(0xFF26302B);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: C.accent,
    brightness: Brightness.dark,
  ).copyWith(
    primary: C.accent,
    surface: C.bg,
    onSurface: C.text,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    splashColor: C.accent.withValues(alpha: 0.10),
    highlightColor: Colors.transparent,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.card,
      indicatorColor: C.accent.withValues(alpha: 0.16),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? C.accent : C.muted);
      }),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: C.cardHi,
      contentTextStyle: TextStyle(color: C.text),
    ),
  );
}
