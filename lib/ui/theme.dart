// Design system: the single source of colours, type and spacing.
//
// Colour has meaning and is used consistently:
//   cyan    → interactive / navigation / selected
//   amber   → main story objective, warnings that need attention soon
//   green   → success, positive change
//   red     → danger, loss, locked by failure
//   violet  → side content, discovery, the alien
// Text never goes below 12px; body copy is 15px.

import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFF05070D);
  static const bgRaised = Color(0xFF080C16);
  static const panel = Color(0xFF0B1220);
  static const panelHi = Color(0xFF111A2C);
  static const border = Color(0xFF1E2A3A);
  static const borderHi = Color(0xFF2C3D55);

  static const text = Color(0xFFE6EDF5);
  static const textDim = Color(0xFF9AA8BA);
  static const textFaint = Color(0xFF66748A);

  static const cyan = Color(0xFF4FD1E8);
  static const amber = Color(0xFFF2B45A);
  static const green = Color(0xFF5BE49B);
  static const red = Color(0xFFFF5A5F);
  static const violet = Color(0xFFA88BFA);

  static Color forValue(double fraction) {
    if (fraction < 0.25) return red;
    if (fraction < 0.5) return amber;
    return green;
  }
}

class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const radius = 6.0;
}

class T {
  static const display = 'Rajdhani';
  static const body = 'IBMPlexSans';
  static const mono = 'IBMPlexMono';

  static const h1 = TextStyle(fontFamily: display, fontSize: 34, fontWeight: FontWeight.w700, color: C.text, letterSpacing: 1.5, height: 1.1);
  static const h2 = TextStyle(fontFamily: display, fontSize: 24, fontWeight: FontWeight.w700, color: C.text, letterSpacing: 1.2, height: 1.15);
  static const h3 = TextStyle(fontFamily: display, fontSize: 18, fontWeight: FontWeight.w600, color: C.text, letterSpacing: 1.0);
  static const label = TextStyle(fontFamily: display, fontSize: 13, fontWeight: FontWeight.w600, color: C.textDim, letterSpacing: 1.6);
  static const bodyL = TextStyle(fontFamily: body, fontSize: 16, color: C.text, height: 1.55);
  static const bodyM = TextStyle(fontFamily: body, fontSize: 15, color: C.text, height: 1.5);
  static const bodyS = TextStyle(fontFamily: body, fontSize: 13, color: C.textDim, height: 1.45);
  static const numM = TextStyle(fontFamily: mono, fontSize: 14, fontWeight: FontWeight.w500, color: C.text);
  static const numS = TextStyle(fontFamily: mono, fontSize: 12, color: C.textDim);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    surface: C.panel,
    primary: C.cyan,
    secondary: C.amber,
    error: C.red,
    onPrimary: C.bg,
    onSurface: C.text,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    fontFamily: T.body,
    textTheme: const TextTheme(
      bodyMedium: T.bodyM,
      bodySmall: T.bodyS,
      titleLarge: T.h2,
      titleMedium: T.h3,
      labelLarge: T.label,
    ),
    dividerColor: C.border,
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: C.panelHi, border: Border.all(color: C.borderHi), borderRadius: BorderRadius.circular(4)),
      textStyle: T.bodyS.copyWith(color: C.text),
      waitDuration: const Duration(milliseconds: 350),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: C.cyan, thumbColor: C.cyan, inactiveTrackColor: C.border),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.cyan : C.textFaint),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.cyan.withAlpha(80) : C.border),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.bgRaised,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Space.radius), borderSide: const BorderSide(color: C.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Space.radius), borderSide: const BorderSide(color: C.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Space.radius), borderSide: const BorderSide(color: C.cyan)),
      labelStyle: T.bodyS,
    ),
    scrollbarTheme: ScrollbarThemeData(thumbColor: WidgetStateProperty.all(C.borderHi)),
  );
}
