import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Palet: kertas hangat, tinta gelap, hijau hutan untuk uang masuk,
/// terakota untuk uang keluar, kuning tua untuk peringatan.
class C {
  static const paper = Color(0xFFF3F0E8);
  static const card = Color(0xFFFBFAF6);
  static const line = Color(0xFFE2DCCD);
  static const ink = Color(0xFF1B2430);
  static const inkSoft = Color(0xFF2B3746);
  static const muted = Color(0xFF7B7568);
  static const out = Color(0xFFB4462B);
  static const inc = Color(0xFF1F7A55);
  static const warn = Color(0xFFC98A12);
  static const paperDim = Color(0xFFE9E4D8);
}

const String kFont = 'Fira';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: C.ink,
    brightness: Brightness.light,
  ).copyWith(
    primary: C.ink,
    onPrimary: Colors.white,
    secondary: C.inc,
    surface: C.paper,
    onSurface: C.ink,
    error: C.out,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: kFont,
    scaffoldBackgroundColor: C.paper,
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
  );
}

/// Gaya angka: lebar digit sama supaya nominal rapi saat berubah.
TextStyle numStyle(double size,
    {Color color = C.ink, FontWeight weight = FontWeight.w700}) {
  return TextStyle(
    fontFamily: kFont,
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: size > 24 ? -0.8 : -0.2,
    fontFeatures: const [ui.FontFeature.tabularFigures()],
  );
}

const TextStyle tLabel = TextStyle(
  fontFamily: kFont,
  fontSize: 12,
  fontWeight: FontWeight.w600,
  color: C.muted,
  letterSpacing: 0.6,
);

const TextStyle tBody = TextStyle(
  fontFamily: kFont,
  fontSize: 14,
  color: C.ink,
  height: 1.35,
);

const TextStyle tTitle = TextStyle(
  fontFamily: kFont,
  fontSize: 20,
  fontWeight: FontWeight.w700,
  color: C.ink,
  letterSpacing: -0.3,
);
