import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tipografía igual a la PWA: Geist para la interfaz e Instrument Serif
/// para titulares editoriales.
abstract final class AppTextStyles {
  static const sansFamily = 'Geist';
  static const displayFamily = 'InstrumentSerif';

  static TextStyle get appBarTitle => TextStyle(
    fontFamily: sansFamily,
    color: AppColors.glassText,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  /// Titular grande con serif (como `font-display` en la PWA).
  static TextStyle get display => TextStyle(
    fontFamily: displayFamily,
    color: AppColors.textStrong,
    fontSize: 40,
    height: 1.05,
    letterSpacing: -0.5,
  );

  static TextStyle get headline => TextStyle(
    fontFamily: sansFamily,
    color: AppColors.textStrong,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  static TextStyle get title => TextStyle(
    fontFamily: sansFamily,
    color: AppColors.textStrong,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get body =>
      TextStyle(fontFamily: sansFamily, color: AppColors.text, height: 1.5);

  static TextStyle get sectionTitle => TextStyle(
    fontFamily: sansFamily,
    color: AppColors.textStrong,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  static TextStyle get cardTitle => TextStyle(
    fontFamily: sansFamily,
    color: AppColors.textStrong,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
}
