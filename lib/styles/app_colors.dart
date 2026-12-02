import 'package:flutter/material.dart';

import 'app_theme_controller.dart';

abstract final class AppColors {
  static bool get _isLight => AppThemeController.instance.isLightMode;

  static Color get background =>
      _isLight ? const Color(0xFFF4F6F9) : const Color(0xFF0D1318);
  static Color get surface =>
      _isLight ? const Color(0xFFFFFFFF) : const Color(0xFF1A242E);
  static Color get glassSurface =>
      _isLight ? const Color(0xB8FFFFFF) : const Color(0xA61A242E);
  static Color get profileSurface =>
      _isLight ? const Color(0xFFDCE7EE) : const Color(0xFF1A242E);
  static Color get profileBorder => glassBorder;
  static Color get glassBorder =>
      _isLight ? const Color(0xE6FFFFFF) : const Color(0x1AFFFFFF);
  static double get glassBorderWidth => _isLight ? 0.8 : 1;
  static Color get primary => accent;
  static Color get onPrimary =>
      _isLight ? Colors.white : const Color(0xFF0D1318);
  static Color get navy => AppPalette.tlaxGo.navy;
  static Color get accent =>
      _isLight ? const Color(0xFF3B6E8C) : const Color(0xFF6DA4C4);
  static Color get accentLight => accent;
  static Color get accentDark =>
      _isLight ? const Color(0xFF23465B) : const Color(0xFF6DA4C4);
  static Color get accentSecondary =>
      _isLight ? const Color(0xFFDCE7EE) : const Color(0x2E6DA4C4);
  static Color get onAccentSecondary =>
      _isLight ? const Color(0xFF23465B) : const Color(0xFF6DA4C4);
  static Color get glassText =>
      _isLight ? const Color(0xFF141E26) : const Color(0xFFF0F4F8);
  static Color get text => glassText;
  static Color get textStrong =>
      _isLight ? const Color(0xFF141E26) : const Color(0xFFF0F4F8);
  static Color get muted =>
      _isLight ? const Color(0xFF5C6B77) : const Color(0xFF8E9EAB);
  static Color get mutedLight =>
      _isLight ? const Color(0xFF5C6B77) : const Color(0xFF8E9EAB);
  static Color get border =>
      _isLight ? const Color(0xFFDCE7EE) : const Color(0x1AFFFFFF);
  static Color get inputBorder =>
      _isLight ? const Color(0xFFDCE7EE) : const Color(0x1AFFFFFF);
  static Color get error =>
      _isLight ? const Color(0xFFEF4444) : const Color(0xFFF87171);
  static Color get header => surface;
  static Color get headerGlass => glassSurface;
  static const onHeader = Colors.white;
  static Color get heroTop => _isLight
      ? Color.lerp(AppPalette.tlaxGo.primary, surface, 0.88)!
      : const Color(0xFF20282F);
  static Color get heroBottom => _isLight
      ? Color.lerp(AppPalette.tlaxGo.navy, surface, 0.92)!
      : const Color(0xFF252F35);
  static Color get heroBorder => _isLight
      ? accent.withValues(alpha: 0.2)
      : accent.withValues(alpha: 0.3);
  static Color get heroText => _isLight ? muted : const Color(0xFF8E9EAB);
  static Color get heroTextOnDark => AppPalette.tlaxGo.heroText;
  static Color get onHero => const Color(0xFFFFFFFF);
  static Color get heroPanel =>
      _isLight ? surface : const Color(0xFF20282F);
  static Color get itineraryTop =>
      _isLight ? surface : const Color(0xFF1A242E);
  static Color get itineraryBottom =>
      _isLight ? accentSecondary : const Color(0xFF202D38);
  static Color get itineraryText => glassText;
  static Color get itineraryAccent => accent;
  static Color get loginTop => heroTop;
  static Color get loginBottom => heroBottom;
  static Color get favorite => accent;
}
