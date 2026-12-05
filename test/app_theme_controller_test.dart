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

  test('uses the PWA dark appearance by default', () {
    expect(controller.palette.id, 'original');
    expect(controller.palette.primary, const Color(0xFF38BDF8));
    expect(controller.palette.navy, const Color(0xFF020617));
    expect(controller.isLightMode, isFalse);
    // Mismos valores que app/globals.css y components/ui de la PWA.
    expect(AppColors.background, const Color(0xFF020617));
    expect(AppColors.surface, const Color(0xFF0F172A));
    expect(AppColors.accent, const Color(0xFF38BDF8));
    expect(AppColors.onPrimary, const Color(0xFF020617));
    expect(AppColors.text, const Color(0xFFE2E8F0));
    expect(AppColors.muted, const Color(0xFF94A3B8));
    expect(AppColors.glassBorder, const Color(0x12FFFFFF));
    expect(AppColors.favorite, const Color(0xFFFB7185));
    expect(AppColors.admin, const Color(0xFFFBBF24));
    expect(AppTheme.current.brightness, Brightness.dark);
  });

  test('persists the selected appearance', () async {
    await controller.setLightMode(true);
    expect(AppColors.background, const Color(0xFFF8FAFC));
    expect(AppColors.surface, const Color(0xFFFFFFFF));
    expect(AppColors.accent, const Color(0xFF0369A1));
    expect(AppColors.textStrong, const Color(0xFF0F172A));
    expect(AppTheme.current.brightness, Brightness.light);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('light_mode_enabled'), isTrue);

    SharedPreferences.setMockInitialValues({'light_mode_enabled': true});
    await controller.load();

    expect(controller.palette.id, 'original');
    expect(controller.isLightMode, isTrue);
  });

  test('allows switching back to dark mode', () async {
    await controller.setLightMode(true);
    await controller.setLightMode(false);

    expect(controller.isLightMode, isFalse);
    expect(AppColors.background, const Color(0xFF020617));
    expect(AppColors.glassBorderWidth, 1);
    expect(AppTheme.current.brightness, Brightness.dark);
  });

  test('uses the PWA fonts', () {
    expect(AppTheme.current.textTheme.bodyMedium?.fontFamily, 'Geist');
  });
}
