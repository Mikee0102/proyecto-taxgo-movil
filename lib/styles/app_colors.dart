import 'package:flutter/material.dart';

import 'app_theme_controller.dart';

/// Colores de la app, alineados con el sistema visual de la PWA Tlax.go
/// (Tailwind: fondo slate-950, acento sky, admin amber, favoritos rose).
///
/// El modo oscuro replica la PWA tal cual. El modo claro usa la misma
/// familia de colores (slate + sky) en tonos claros.
abstract final class AppColors {
  static bool get _isLight => AppThemeController.instance.isLightMode;

  // ---------- Escala Tailwind usada por la PWA ----------
  static const _slate50 = Color(0xFFF8FAFC);
  static const _slate100 = Color(0xFFF1F5F9);
  static const _slate200 = Color(0xFFE2E8F0);
  static const _slate300 = Color(0xFFCBD5E1);
  static const _slate400 = Color(0xFF94A3B8);
  static const _slate500 = Color(0xFF64748B);
  static const _slate600 = Color(0xFF475569);
  static const _slate700 = Color(0xFF334155);
  static const _slate900 = Color(0xFF0F172A);
  static const _slate950 = Color(0xFF020617);
  static const _sky100 = Color(0xFFE0F2FE);
  static const _sky300 = Color(0xFF7DD3FC);
  static const _sky400 = Color(0xFF38BDF8);
  static const _sky500 = Color(0xFF0EA5E9);
  static const _sky700 = Color(0xFF0369A1);
  static const _sky800 = Color(0xFF075985);

  // ---------- Fondos y superficies ----------
  static Color get background => _isLight ? _slate50 : _slate950;
  static Color get surface => _isLight ? Colors.white : _slate900;

  /// Superficie translúcida (equivale a `bg-white/[0.02]` sobre slate-950).
  static Color get glassSurface =>
      _isLight ? const Color(0xE6FFFFFF) : const Color(0xB30F172A);
  static Color get profileSurface => _isLight ? _slate100 : _slate900;
  static Color get profileBorder => glassBorder;

  /// Borde fino (`border-white/[0.07]` en la PWA).
  static Color get glassBorder =>
      _isLight ? _slate200 : const Color(0x12FFFFFF);
  static double get glassBorderWidth => 1;

  // ---------- Acento (sky) ----------
  static Color get primary => accent;
  static Color get onPrimary => _isLight ? Colors.white : _slate950;
  static Color get navy => _slate950;
  static Color get accent => _isLight ? _sky700 : _sky400;
  static Color get accentLight => _isLight ? _sky500 : _sky300;
  static Color get accentDark => _isLight ? _sky800 : _sky400;
  static Color get accentSecondary =>
      _isLight ? _sky100 : const Color(0x1F38BDF8);
  static Color get onAccentSecondary => _isLight ? _sky800 : _sky300;

  // ---------- Texto ----------
  static Color get glassText => _isLight ? _slate900 : _slate200;
  static Color get text => _isLight ? _slate700 : _slate200;
  static Color get textStrong => _isLight ? _slate900 : _slate50;
  static Color get muted => _isLight ? _slate500 : _slate400;
  static Color get mutedLight => _isLight ? _slate400 : _slate500;

  // ---------- Bordes y estados ----------
  static Color get border => _isLight ? _slate200 : const Color(0x1AFFFFFF);
  static Color get inputBorder =>
      _isLight ? _slate300 : const Color(0x1AFFFFFF);
  static Color get error =>
      _isLight ? const Color(0xFFEF4444) : const Color(0xFFF87171);
  static Color get success =>
      _isLight ? const Color(0xFF059669) : const Color(0xFF34D399);

  /// Favoritos y "me gusta" (rose en la PWA).
  static Color get favorite =>
      _isLight ? const Color(0xFFE11D48) : const Color(0xFFFB7185);

  /// Elementos de administrador (amber en la PWA).
  static Color get admin =>
      _isLight ? const Color(0xFFD97706) : const Color(0xFFFBBF24);

  // ---------- Encabezados y héroe ----------
  static Color get header => surface;
  static Color get headerGlass =>
      _isLight ? const Color(0xE6FFFFFF) : const Color(0xCC020617);
  static const onHeader = Colors.white;
  static Color get heroTop => _isLight ? const Color(0xFFF0F9FF) : _slate900;
  static Color get heroBottom => _isLight ? _slate50 : _slate950;
  static Color get heroBorder =>
      _isLight ? accent.withValues(alpha: 0.18) : const Color(0x1AFFFFFF);
  static Color get heroText => _isLight ? _slate600 : _slate400;
  static Color get heroTextOnDark => _slate400;
  static Color get onHero => Colors.white;
  static Color get heroPanel => _isLight ? Colors.white : _slate900;

  // ---------- Itinerarios y login ----------
  static Color get itineraryTop => surface;
  static Color get itineraryBottom => _isLight ? _sky100 : _slate950;
  static Color get itineraryText => glassText;
  static Color get itineraryAccent => accent;
  static Color get loginTop => heroTop;
  static Color get loginBottom => heroBottom;
}
