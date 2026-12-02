import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tlaxgomobil/styles/app_colors.dart';
import 'package:tlaxgomobil/styles/app_theme.dart';
import 'package:tlaxgomobil/styles/app_theme_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final controller = AppThemeController.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await controller.load();
  });

  test('uses the requested light appearance by default', () {
    expect(controller.palette.id, 'original');
    expect(controller.palette.primary, const Color(0xFF3B6E8C));
    expect(controller.palette.navy, const Color(0xFF0D1318));
    expect(controller.palette.accent, const Color(0xFF3B6E8C));
    expect(controller.palette.accentLight, const Color(0xFF6DA4C4));
    expect(controller.palette.accentDark, const Color(0xFF23465B));
    expect(controller.isLightMode, isTrue);
    expect(AppColors.header, const Color(0xFFFFFFFF));
    expect(AppColors.headerGlass, const Color(0xB8FFFFFF));
    expect(AppColors.background, const Color(0xFFF4F6F9));
    expect(AppColors.glassSurface, const Color(0xB8FFFFFF));
    expect(AppColors.glassBorder, const Color(0xE6FFFFFF));
    expect(AppColors.glassBorderWidth, 0.8);
    expect(AppColors.accent, const Color(0xFF3B6E8C));
    expect(AppColors.accentSecondary, const Color(0xFFDCE7EE));
    expect(AppColors.onAccentSecondary, const Color(0xFF23465B));
    expect(AppColors.textStrong, const Color(0xFF141E26));
    expect(AppColors.muted, const Color(0xFF5C6B77));
    expect(AppColors.itineraryTop, const Color(0xFFFFFFFF));
    expect(AppColors.itineraryBottom, const Color(0xFFDCE7EE));
    expect(AppTheme.current.brightness, Brightness.light);
  });

  test('persists the selected appearance', () async {
    await controller.setLightMode(false);
    await controller.setLightMode(true);
    expect(AppColors.header, const Color(0xFFFFFFFF));
    expect(AppColors.headerGlass, const Color(0xB8FFFFFF));
    expect(AppColors.background, const Color(0xFFF4F6F9));
    expect(AppColors.glassSurface, const Color(0xB8FFFFFF));
    expect(AppTheme.current.brightness, Brightness.light);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('light_mode_enabled'), isTrue);

    SharedPreferences.setMockInitialValues({'light_mode_enabled': true});
    await controller.load();

    expect(controller.palette.id, 'original');
    expect(controller.isLightMode, isTrue);
  });

  test('allows switching back to dark mode', () async {
    await controller.setLightMode(false);

    expect(controller.isLightMode, isFalse);
    expect(AppColors.background, const Color(0xFF0D1318));
    expect(AppColors.glassSurface, const Color(0xA61A242E));
    expect(AppColors.glassBorder, const Color(0x1AFFFFFF));
    expect(AppColors.glassBorderWidth, 1);
    expect(AppColors.accent, const Color(0xFF6DA4C4));
    expect(AppColors.accentSecondary, const Color(0x2E6DA4C4));
    expect(AppColors.onAccentSecondary, const Color(0xFF6DA4C4));
    expect(AppColors.textStrong, const Color(0xFFF0F4F8));
    expect(AppColors.muted, const Color(0xFF8E9EAB));
    expect(AppColors.itineraryTop, const Color(0xFF1A242E));
    expect(AppColors.itineraryBottom, const Color(0xFF202D38));
    expect(AppTheme.current.brightness, Brightness.dark);
  });
}
