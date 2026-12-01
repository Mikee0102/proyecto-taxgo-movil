import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BiometricService {
  static final LocalAuthentication _auth = LocalAuthentication();
  static const String _prefKey = 'lock_itinerary_enabled';

  static DateTime? _lastUnlockedTime;
  static const Duration _gracePeriod = Duration(minutes: 3);
  static bool _isAuthenticating = false;

  /// Verifica si el teléfono tiene sensor biométrico o bloqueo de pantalla (PIN/Patrón)
  static Future<bool> isBiometricAvailable() async {
    if (kIsWeb) return false; // local_auth no está soportado en Web

    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool isDeviceSupported = await _auth.isDeviceSupported();
      return canAuthenticateWithBiometrics || isDeviceSupported;
    } on PlatformException catch (e) {
      debugPrint('Error verificando biometría: ${e.code} - ${e.message}');
      return false;
    }
  }

  /// Lee si el usuario activó el bloqueo desde su perfil
  static Future<bool> isLockEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey) ?? false;
  }

  /// Activa o desactiva la preferencia (pide autenticación al activarlo)
  static Future<bool> setLockEnabled(bool value) async {
    if (value) {
      // Verifica primero que el dispositivo tenga algún método de seguridad configurado
      final available = await isBiometricAvailable();
      if (!available) return false;

      final authenticated = await authenticate(
        reason: 'Confirma tu identidad para activar el bloqueo de itinerarios',
        forceAuth: true,
      );
      if (!authenticated) return false;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, value);

    // Si se desactiva el bloqueo, limpiamos la marca de tiempo
    if (!value) {
      clearSession();
    }
    return true;
  }

  /// Ejecuta la validación biométrica (con respaldo de PIN/Patrón del teléfono)
  static Future<bool> authenticate({
    String reason = 'Verifica tu identidad para ver tu itinerario',
    bool forceAuth = false,
  }) async {
    if (kIsWeb) return true;

    // 1. Validar tiempo de gracia
    if (!forceAuth && _lastUnlockedTime != null) {
      if (DateTime.now().difference(_lastUnlockedTime!) < _gracePeriod) {
        return true;
      }
    }

    // 2. Evitar múltiples llamadas simultáneas al sensor
    if (_isAuthenticating) return false;
    _isAuthenticating = true;

    try {
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      if (didAuthenticate) {
        _lastUnlockedTime = DateTime.now();
      }
      return didAuthenticate;
    } on PlatformException catch (e) {
      debugPrint('Error en autenticación biométrica: ${e.code} - ${e.message}');
      return false;
    } finally {
      _isAuthenticating = false;
    }
  }

  /// Llamar al cerrar sesión en AuthService.signOut()
  static void clearSession() {
    _lastUnlockedTime = null;
  }
}