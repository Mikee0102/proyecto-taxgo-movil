import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';
import 'app_theme_controller.dart';

abstract class AppThemeVariant {
  const AppThemeVariant();

  ThemeData build();
}

class _LightAppThemeVariant extends AppThemeVariant {
  const _LightAppThemeVariant();

  @override
  ThemeData build() => AppTheme._build(Brightness.light);
}

class _DarkAppThemeVariant extends AppThemeVariant {
  const _DarkAppThemeVariant();

  @override
  ThemeData build() => AppTheme._build(Brightness.dark);
}

abstract final class AppTheme {
  static const _lightVariant = _LightAppThemeVariant();
  static const _darkVariant = _DarkAppThemeVariant();

  static AppThemeVariant get _activeVariant =>
      AppThemeController.instance.isLightMode ? _lightVariant : _darkVariant;

  static ThemeData get current => _activeVariant.build();

  // Radios de la PWA: botones redondos (rounded-full), campos rounded-xl
  // y tarjetas rounded-2xl, sin sombras.
  static const _fieldRadius = BorderRadius.all(Radius.circular(12));
  static const _cardRadius = BorderRadius.all(Radius.circular(16));

  static ThemeData _build(Brightness brightness) {
    final base = brightness == Brightness.light
        ? ThemeData.light().textTheme
        : ThemeData.dark().textTheme;

    OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: _fieldRadius,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTextStyles.sansFamily,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accent,
        brightness: brightness,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        secondary: AppColors.accent,
        onSecondary: AppColors.onPrimary,
        secondaryContainer: AppColors.accentSecondary,
        onSecondaryContainer: AppColors.onAccentSecondary,
        tertiary: AppColors.favorite,
        surface: AppColors.surface,
        onSurface: AppColors.textStrong,
        onSurfaceVariant: AppColors.muted,
        outline: AppColors.border,
        outlineVariant: AppColors.glassBorder,
        error: AppColors.error,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.headerGlass,
        foregroundColor: AppColors.glassText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppTextStyles.appBarTitle,
        shape: Border(bottom: BorderSide(color: AppColors.glassBorder)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.glassSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: _cardRadius,
          side: BorderSide(
            color: AppColors.glassBorder,
            width: AppColors.glassBorderWidth,
          ),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: _cardRadius,
          side: BorderSide(color: AppColors.glassBorder),
        ),
        titleTextStyle: AppTextStyles.sectionTitle,
        contentTextStyle: AppTextStyles.body,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.mutedLight,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surface,
        contentTextStyle: TextStyle(
          fontFamily: AppTextStyles.sansFamily,
          color: AppColors.textStrong,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: AppColors.accent,
        closeIconColor: AppColors.muted,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: _fieldRadius,
          side: BorderSide(color: AppColors.border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
          disabledForegroundColor: AppColors.onPrimary,
          minimumSize: const Size(double.infinity, 48),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: AppTextStyles.sansFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          backgroundColor: AppColors.glassSurface,
          minimumSize: const Size(0, 48),
          side: BorderSide(color: AppColors.border),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: AppTextStyles.sansFamily,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: AppTextStyles.sansFamily,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.glassSurface,
        selectedColor: AppColors.accentSecondary,
        side: BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: AppTextStyles.sansFamily,
          color: AppColors.text,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.glassSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: fieldBorder(AppColors.inputBorder),
        enabledBorder: fieldBorder(AppColors.inputBorder),
        focusedBorder: fieldBorder(
          AppColors.accent.withValues(alpha: 0.6),
          1.4,
        ),
        errorBorder: fieldBorder(AppColors.error, 1.2),
        focusedErrorBorder: fieldBorder(AppColors.error, 1.4),
        labelStyle: TextStyle(color: AppColors.muted),
        floatingLabelStyle: TextStyle(color: AppColors.accent),
        hintStyle: TextStyle(color: AppColors.mutedLight),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.accent,
      ),
      dividerColor: AppColors.border,
      dividerTheme: DividerThemeData(color: AppColors.border, thickness: 1),
      textTheme: base
          .apply(
            fontFamily: AppTextStyles.sansFamily,
            bodyColor: AppColors.text,
            displayColor: AppColors.textStrong,
          )
          .copyWith(
            headlineSmall: AppTextStyles.headline,
            titleMedium: AppTextStyles.title,
            bodyMedium: AppTextStyles.body,
          ),
    );
  }
}
