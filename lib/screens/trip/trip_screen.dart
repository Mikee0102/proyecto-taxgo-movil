import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/trip.dart';
import '../../services/biometric_service.dart';
import '../../services/trip_service.dart';
import '../../styles/app_colors.dart';
import '../../widgets/glass_surface.dart';

/// Modo viaje: sigue un itinerario parada por parada.
///
/// La ubicación solo se usa con la pantalla abierta (sin segundo plano) para
/// detectar la llegada a una parada. No se guarda el recorrido.
class TripScreen extends StatefulWidget {
  const TripScreen({
    super.key,
    required this.tripId,
    required this.itineraryId,
  });

  final String tripId;
  final String itineraryId;

  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  /// Distancia para marcar la llegada automáticamente.
  static const double _arrivalRadiusMeters = 120;
  static const int _extendMinutes = 15;

  late final Stream<Trip?> _tripStream = TripService.watchTrip(widget.tripId);
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _itineraryStream =
      FirebaseFirestore.instance
          .collection('itineraries')
          .doc(widget.itineraryId)
          .snapshots();

  bool _authorized = false;
  bool _checkingAuth = true;

  StreamSubscription<Position>? _positionSub;
  Position? _position;
  String? _locationProblem;

  Timer? _ticker;
  DateTime _now = DateTime.now();

  /// Paradas a las que ya se intentó marcar llegada automática, para no
  /// repetir la escritura con cada lectura de GPS.
  final Set<String> _autoArrivalSent = {};

  Trip? _lastTrip;
  Map<String, TripStop> _stopsById = const {};

  @override
  void initState() {
    super.initState();
    _checkAccess();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Seguridad: el viaje revela a dónde va la persona, así que se protege con
  // la misma huella/PIN que la sección de itinerarios.
  // ---------------------------------------------------------------------------

  Future<void> _checkAccess() async {
    setState(() => _checkingAuth = true);
    final lockEnabled = await BiometricService.isLockEnabled();
    final ok =
        !lockEnabled ||
        await BiometricService.authenticate(
          reason: 'Confirma tu identidad para ver tu viaje',
        );
    if (!mounted) return;
    setState(() {
      _authorized = ok;
      _checkingAuth = false;
    });
    if (ok) {
      _startLocation();
      _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Ubicación (solo en primer plano)
  // ---------------------------------------------------------------------------

  Future<void> _startLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(
          () => _locationProblem =
              'La ubicación está apagada. Puedes marcar tus llegadas a mano.',
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(
          () => _locationProblem =
              'Sin permiso de ubicación. Puedes marcar tus llegadas a mano.',
        );
        return;
      }

      _positionSub =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 20,
            ),
          ).listen(
            (position) {
              if (!mounted) return;
              setState(() {
                _position = position;
                _locationProblem = null;
              });
              _maybeAutoArrive();
            },
            onError: (Object error) {
              if (!mounted) return;
              setState(
                () => _locationProblem =
                    'No se pudo leer tu ubicación. Marca tus llegadas a mano.',
              );
            },
          );
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _locationProblem =
            'No se pudo leer tu ubicación. Marca tus llegadas a mano.',
      );
    }
  }

  double? _distanceTo(TripStop? stop) {
    final position = _position;
    final place = stop?.place;
    if (position == null || place == null) return null;
    return Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      place.lat,
      place.lon,
    );
  }

  void _maybeAutoArrive() {
    final trip = _lastTrip;
    if (trip == null || trip.status != TripStatus.active) return;
    final stopId = trip.currentStopId;
    if (stopId == null || _autoArrivalSent.contains(stopId)) return;
    if (trip.progressOf(stopId).status != StopStatus.pending) return;

    final distance = _distanceTo(_stopsById[stopId]);
    if (distance == null || distance > _arrivalRadiusMeters) return;

    _autoArrivalSent.add(stopId);
    _run(
      TripService.markArrived(widget.tripId, stopId, auto: true),
      success: 'Llegaste a ${_stopsById[stopId]?.title ?? 'tu parada'}.',
    );
  }

  // ---------------------------------------------------------------------------
  // Acciones
  // ---------------------------------------------------------------------------

  /// Las escrituras no se esperan para que todo funcione sin conexión: la
  /// caché de Firestore actualiza la pantalla al instante.
  void _run(Future<void> write, {String? success}) {
    if (success != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(success)));
    }
    write.catchError((Object error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar el cambio: $error')),
      );
    });
  }

  Future<void> _openDirections(TripPlace place) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&destination=${place.lat},${place.lon}',
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el mapa.')),
      );
    }
  }

  Future<void> _confirmCancel() async {
    final result = await showModalBottomSheet<(CancelReason, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _CancelTripSheet(),
    );
    if (result == null || !mounted) return;

    final (reason, note) = result;
    final messenger = ScaffoldMessenger.of(context);
    _run(TripService.cancel(widget.tripId, reason: reason, note: note));
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Cancelaste el viaje.')),
    );
  }

  void _finishTrip() {
    final messenger = ScaffoldMessenger.of(context);
    _run(TripService.finish(widget.tripId));
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('¡Viaje terminado! Gracias por recorrer Tlaxcala.'),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_checkingAuth) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_authorized) return _buildLocked();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _itineraryStream,
      builder: (context, itinerarySnapshot) {
        final itinerary = itinerarySnapshot.data?.data();
        if (itinerary != null) {
          _stopsById = {
            for (final stop in TripStop.fromItinerary(itinerary)) stop.id: stop,
          };
        }

        return StreamBuilder<Trip?>(
          stream: _tripStream,
          builder: (context, tripSnapshot) {
            final trip = tripSnapshot.data;
            _lastTrip = trip;
            // Al pasar a la siguiente parada puede que ya estés cerca de ella.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _maybeAutoArrive();
            });

            return Scaffold(
              backgroundColor: AppColors.background,
              appBar: AppBar(
                title: Text(
                  trip?.itineraryTitle ?? 'Modo viaje',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                backgroundColor: AppColors.headerGlass,
                foregroundColor: AppColors.glassText,
                elevation: 0,
                actions: [
                  if (trip?.status == TripStatus.active)
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'cancel') _confirmCancel();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'cancel',
                          child: ListTile(
                            leading: Icon(Icons.cancel_outlined),
                            title: Text('Cancelar viaje'),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              body: _buildBody(trip, tripSnapshot, itinerarySnapshot),
            );
          },
        );
      },
    );
  }

  Widget _buildBody(
    Trip? trip,
    AsyncSnapshot<Trip?> tripSnapshot,
    AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> itinerarySnapshot,
  ) {
    if (tripSnapshot.hasError || itinerarySnapshot.hasError) {
      return _message(
        'No se pudo cargar tu viaje. Revisa tu conexión.',
        Icons.error_outline_rounded,
      );
    }
    if (trip == null || itinerarySnapshot.data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (trip.status != TripStatus.active) {
      return _message(
        trip.status == TripStatus.cancelled
            ? 'Este viaje se canceló'
                  '${trip.cancelReason != null ? ': ${trip.cancelReason!.label.toLowerCase()}' : ''}.'
            : 'Este viaje ya terminó.',
        Icons.flag_outlined,
      );
    }

    final currentId = trip.currentStopId;
    final current = currentId == null ? null : _stopsById[currentId];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _buildProgress(trip),
        if (_locationProblem != null) ...[
          const SizedBox(height: 12),
          _buildNotice(_locationProblem!, Icons.location_off_outlined),
        ],
        const SizedBox(height: 16),
        if (currentId == null)
          _buildFinished(trip)
        else
          _buildCurrentStop(trip, currentId, current),
        const SizedBox(height: 24),
        Text(
          'Todas las paradas',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textStrong,
          ),
        ),
        const SizedBox(height: 8),
        ...trip.stopIds.asMap().entries.map(
          (entry) => _buildStopRow(trip, entry.key, entry.value),
        ),
      ],
    );
  }

  Widget _buildProgress(Trip trip) {
    final elapsed = trip.startedAt == null
        ? null
        : _now.difference(trip.startedAt!);
    return GlassSurface(
      padding: const EdgeInsets.all(18),
      borderRadius: BorderRadius.circular(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${trip.finishedCount} de ${trip.stopIds.length} paradas',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textStrong,
                  ),
                ),
              ),
              if (elapsed != null)
                Text(
                  'En camino ${_formatDuration(elapsed)}',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: trip.fraction),
              duration: const Duration(milliseconds: 450),
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor: AppColors.accent.withValues(alpha: 0.12),
                color: AppColors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStop(Trip trip, String stopId, TripStop? stop) {
    final progress = trip.progressOf(stopId);
    final arrived = progress.status == StopStatus.arrived;
    final distance = _distanceTo(stop);
    final place = stop?.place;

    // Tiempo que queda en la parada: duración + minutos extra desde la llegada.
    Duration? remaining;
    if (arrived && progress.arrivedAt != null && stop != null) {
      final planned = Duration(
        minutes: stop.durationMinutes + progress.extraMinutes,
      );
      remaining = planned - _now.difference(progress.arrivedAt!);
    }

    return GlassSurface(
      padding: const EdgeInsets.all(18),
      borderRadius: BorderRadius.circular(20),
      borderColor: AppColors.accent.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            arrived ? 'ESTÁS EN' : 'SIGUIENTE PARADA',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w800,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            stop?.title ?? 'Parada no disponible',
            style: TextStyle(
              fontSize: 21,
              height: 1.15,
              fontWeight: FontWeight.w800,
              color: AppColors.textStrong,
            ),
          ),
          if (place != null) ...[
            const SizedBox(height: 6),
            _iconLine(Icons.place_outlined, place.label),
          ],
          if (stop?.time != null) ...[
            const SizedBox(height: 4),
            _iconLine(Icons.schedule_rounded, 'Hora sugerida: ${stop!.time}'),
          ],
          if (!arrived && distance != null) ...[
            const SizedBox(height: 4),
            _iconLine(Icons.near_me_outlined, 'A ${_formatDistance(distance)}'),
          ],
          if (stop?.notes != null) ...[
            const SizedBox(height: 10),
            _buildNotice(stop!.notes!, Icons.lightbulb_outline_rounded),
          ],
          if (remaining != null) ...[
            const SizedBox(height: 14),
            _buildTimeLeft(remaining, progress.extraMinutes),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!arrived)
                FilledButton.icon(
                  onPressed: () => _run(
                    TripService.markArrived(widget.tripId, stopId),
                    success: 'Llegada registrada.',
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('Ya llegué'),
                )
              else
                FilledButton.icon(
                  onPressed: () => _run(
                    TripService.markDone(
                      widget.tripId,
                      stopId,
                      hadArrived: true,
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Seguir a la siguiente'),
                ),
              if (arrived)
                OutlinedButton.icon(
                  onPressed: () => _run(
                    TripService.extend(widget.tripId, stopId, _extendMinutes),
                    success: 'Agregaste $_extendMinutes min en este lugar.',
                  ),
                  icon: const Icon(Icons.more_time_rounded),
                  label: const Text('+$_extendMinutes min'),
                ),
              if (!arrived && place != null)
                OutlinedButton.icon(
                  onPressed: () => _openDirections(place),
                  icon: const Icon(Icons.directions_outlined),
                  label: const Text('Cómo llegar'),
                ),
              TextButton(
                onPressed: () => _run(
                  TripService.skip(widget.tripId, stopId),
                  success: 'Saltaste esta parada.',
                ),
                child: const Text('Saltar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeLeft(Duration remaining, int extraMinutes) {
    final over = remaining.isNegative;
    final color = over ? AppColors.error : AppColors.success;
    final text = over
        ? 'Tiempo cumplido hace ${_formatDuration(-remaining)}'
        : 'Te quedan ${_formatDuration(remaining)} aquí';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              extraMinutes > 0 ? '$text (+$extraMinutes min)' : text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textStrong,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinished(Trip trip) {
    final skipped = trip.stopIds
        .where((id) => trip.progressOf(id).status == StopStatus.skipped)
        .length;
    final visited = trip.stopIds.length - skipped;
    return GlassSurface(
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          Icon(Icons.emoji_events_outlined, size: 48, color: AppColors.accent),
          const SizedBox(height: 10),
          Text(
            '¡Completaste el recorrido!',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textStrong,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Visitaste $visited ${visited == 1 ? 'lugar' : 'lugares'}'
            '${skipped > 0 ? ' y saltaste $skipped' : ''}.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _finishTrip,
            icon: const Icon(Icons.flag_rounded),
            label: const Text('Terminar viaje'),
          ),
        ],
      ),
    );
  }

  Widget _buildStopRow(Trip trip, int index, String stopId) {
    final stop = _stopsById[stopId];
    final progress = trip.progressOf(stopId);
    final isCurrent = trip.currentStopId == stopId;

    final (IconData icon, Color color) = switch (progress.status) {
      StopStatus.done => (Icons.check_circle_rounded, AppColors.success),
      StopStatus.skipped => (Icons.remove_circle_outline, AppColors.muted),
      StopStatus.arrived => (Icons.place_rounded, AppColors.accent),
      StopStatus.pending =>
        isCurrent
            ? (Icons.radio_button_checked, AppColors.accent)
            : (Icons.radio_button_unchecked, AppColors.mutedLight),
    };

    final subtitle = [
      if (stop?.time != null) stop!.time!,
      if (stop?.place != null) stop!.place!.label,
      if (progress.status == StopStatus.skipped) 'Saltada',
    ].join(' · ');

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(
        stop?.title ?? 'Parada ${index + 1} (ya no está en el itinerario)',
        style: TextStyle(
          color: AppColors.textStrong,
          fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
          decoration: progress.status == StopStatus.skipped
              ? TextDecoration.lineThrough
              : null,
        ),
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(subtitle, style: TextStyle(color: AppColors.muted)),
      trailing: progress.status == StopStatus.skipped
          ? TextButton(
              onPressed: () => _run(TripService.reopen(widget.tripId, stopId)),
              child: const Text('Reabrir'),
            )
          : null,
    );
  }

  Widget _buildLocked() {
    return Scaffold(
      appBar: AppBar(title: const Text('Viaje protegido')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 72, color: AppColors.muted),
              const SizedBox(height: 16),
              const Text(
                'Tu viaje está protegido',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Usa tu huella digital o el PIN de tu dispositivo para verlo.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _checkAccess,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Desbloquear'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconLine(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.muted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
      ],
    );
  }

  Widget _buildNotice(String text, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.accentDark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(String text, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.accentDark),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    if (minutes < 1) return 'menos de 1 min';
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0 ? '$hours h' : '$hours h $rest min';
  }

  static String _formatDistance(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }
}

/// Hoja para cancelar el viaje con un motivo.
class _CancelTripSheet extends StatefulWidget {
  const _CancelTripSheet();

  @override
  State<_CancelTripSheet> createState() => _CancelTripSheetState();
}

class _CancelTripSheetState extends State<_CancelTripSheet> {
  CancelReason? _reason;
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Por qué cancelas el viaje?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textStrong,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tu progreso se guarda. Nos ayuda a mejorar los recorridos.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CancelReason.values
                  .map(
                    (reason) => ChoiceChip(
                      label: Text(reason.label),
                      selected: _reason == reason,
                      onSelected: (_) => setState(() => _reason = reason),
                    ),
                  )
                  .toList(),
            ),
            if (_reason == CancelReason.safety) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Si estás en peligro, llama al 911.',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textStrong,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLength: 200,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Comentario (opcional)',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Seguir con el viaje'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _reason == null
                      ? null
                      : () => Navigator.of(
                          context,
                        ).pop((_reason!, _noteController.text)),
                  child: const Text('Cancelar viaje'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
