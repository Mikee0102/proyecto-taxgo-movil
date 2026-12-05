import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPalette {
  const AppPalette({
    required this.id,
    required this.name,
    required this.primary,
    required this.navy,
    required this.accent,
    required this.accentLight,
    required this.accentDark,
    required this.heroTop,
    required this.heroBorder,
    required this.heroText,
  });

  final String id;
  final String name;
  final Color primary;
  final Color navy;
  final Color accent;
  final Color accentLight;
  final Color accentDark;
  final Color heroTop;
  final Color heroBorder;
  final Color heroText;

  // Mismos colores que la PWA Tlax.go (slate-950 + sky).
  static const tlaxGo = AppPalette(
    id: 'original',
    name: 'Tlax.Go',
    primary: Color(0xFF38BDF8),
    navy: Color(0xFF020617),
    accent: Color(0xFF38BDF8),
    accentLight: Color(0xFF7DD3FC),
    accentDark: Color(0xFF0369A1),
    heroTop: Color(0xFF0F172A),
    heroBorder: Color(0x12FFFFFF),
    heroText: Color(0xFF94A3B8),
  );
}

class AppThemeController extends ChangeNotifier {
  AppThemeController._();

  static final instance = AppThemeController._();
  static const _lightModePreferenceKey = 'light_mode_enabled';

  // Oscuro por defecto, igual que la PWA.
  bool _isLightMode = false;

  AppPalette get palette => AppPalette.tlaxGo;
  bool get isLightMode => _isLightMode;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    _isLightMode = preferences.getBool(_lightModePreferenceKey) ?? false;
  }

  Future<void> setLightMode(bool enabled) async {
    if (_isLightMode == enabled) return;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_lightModePreferenceKey, enabled);
    _isLightMode = enabled;
    notifyListeners();
  }
}
