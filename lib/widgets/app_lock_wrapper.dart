import 'package:flutter/material.dart';
import '../services/biometric_service.dart';
import '../styles/app_colors.dart';

class AppLockWrapper extends StatefulWidget {
  const AppLockWrapper({
    super.key,
    required this.child,
    required this.onSignOut,
    this.lockTimeout = const Duration(minutes: 1),
  });

  final Widget child;
  final Future<void> Function() onSignOut;
  final Duration lockTimeout;

  @override
  State<AppLockWrapper> createState() => _AppLockWrapperState();
}

class _AppLockWrapperState extends State<AppLockWrapper>
    with WidgetsBindingObserver {
  bool _isChecking = true;
  bool _isUnlocked = false;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _verifyAccess();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 1. Cuando la app pasa a segundo plano (minimizada o pantalla bloqueada)
    if (state == AppLifecycleState.paused) {
      if (_isUnlocked) {
        _pausedAt ??= DateTime.now();
      }
      return;
    }

    // 2. Cuando el usuario regresa a la app
    if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;

      if (pausedAt != null && _isUnlocked) {
        final elapsed = DateTime.now().difference(pausedAt);
        if (elapsed >= widget.lockTimeout) {
          setState(() => _isUnlocked = false);
          _verifyAccess();
        }
      }
    }
  }

  Future<void> _verifyAccess() async {
    setState(() => _isChecking = true);

    final lockEnabled = await BiometricService.isLockEnabled();

    if (!lockEnabled) {
      if (!mounted) return;
      setState(() {
        _isUnlocked = true;
        _isChecking = false;
      });
      return;
    }

    final authenticated = await BiometricService.authenticate(
      reason: 'Verifica tu identidad para continuar en Tlax.Go',
      forceAuth: true,
    );

    if (!mounted) return;
    setState(() {
      _isUnlocked = authenticated;
      _isChecking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_isUnlocked) {
      return widget.child;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.fingerprint_rounded,
                  size: 48,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Tlax.Go está bloqueado',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textStrong,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Usa tu huella digital o el PIN de tu dispositivo para acceder a tu cuenta.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _verifyAccess,
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Desbloquear con huella o PIN'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () async {
                  BiometricService.clearSession();
                  await widget.onSignOut();
                },
                child: Text(
                  'Cerrar sesión e ingresar con contraseña',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}