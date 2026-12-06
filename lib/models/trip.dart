import 'package:cloud_firestore/cloud_firestore.dart';

/// Lugar del mapa ligado a una parada (lo guarda la PWA en `activity.place`).
class TripPlace {
  const TripPlace({
    required this.name,
    required this.lat,
    required this.lon,
    this.municipality,
    this.category,
  });

  final String name;
  final double lat;
  final double lon;
  final String? municipality;
  final String? category;

  static TripPlace? fromRaw(dynamic raw) {
    if (raw is! Map) return null;
    final lat = raw['lat'];
    final lon = raw['lon'];
    if (lat is! num || lon is! num) return null;
    final name = raw['name']?.toString().trim() ?? '';
    final municipality = raw['municipality']?.toString().trim();
    return TripPlace(
      name: name.isEmpty ? 'Ubicación' : name,
      lat: lat.toDouble(),
      lon: lon.toDouble(),
      municipality: municipality == null || municipality.isEmpty
          ? null
          : municipality,
      category: raw['category']?.toString(),
    );
  }

  /// Texto corto para mostrar debajo del título de la parada.
  String get label {
    if (category != 'municipality' && municipality != null) {
      return '$name · $municipality';
    }
    return name;
  }
}

/// Una parada del itinerario, leída del catálogo `itineraries/{id}`.
class TripStop {
  const TripStop({
    required this.id,
    required this.dayIndex,
    required this.title,
    required this.durationMinutes,
    this.time,
    this.notes,
    this.place,
  });

  /// Id fijo de la parada. Si el itinerario es anterior a los ids, se usa la
  /// posición (`d0-a2`), que deja de ser fiable si el admin reordena paradas.
  final String id;
  final int dayIndex;
  final String title;
  final int durationMinutes;
  final String? time;
  final String? notes;
  final TripPlace? place;

  /// Convierte los días del itinerario (formato compartido con la PWA) en una
  /// lista plana de paradas en orden.
  static List<TripStop> fromItinerary(Map<String, dynamic> itinerary) {
    final rawDays = itinerary['days'] ?? itinerary['itinerary_days'];
    if (rawDays is! List) return const [];

    final stops = <TripStop>[];
    for (var d = 0; d < rawDays.length; d++) {
      final day = rawDays[d];
      if (day is! Map) continue;
      final activities = day['activities'] ?? day['items'];
      if (activities is! List) continue;

      for (var a = 0; a < activities.length; a++) {
        final activity = activities[a];
        if (activity is! Map) continue;

        final rawId = activity['id']?.toString().trim() ?? '';
        final title = activity['title']?.toString().trim() ?? '';
        final minutes = activity['duration_minutes'];
        final time = (activity['start_time'] ?? activity['time'])
            ?.toString()
            .trim();
        final notes = activity['notes']?.toString().trim();

        stops.add(
          TripStop(
            id: rawId.isNotEmpty ? rawId : 'd$d-a$a',
            dayIndex: d,
            title: title.isEmpty ? 'Parada ${a + 1}' : title,
            durationMinutes: minutes is num && minutes > 0
                ? minutes.toInt()
                : 60,
            time: time == null || time.isEmpty ? null : time,
            notes: notes == null || notes.isEmpty ? null : notes,
            place: TripPlace.fromRaw(activity['place']),
          ),
        );
      }
    }
    return stops;
  }
}

enum StopStatus { pending, arrived, done, skipped }

/// Progreso de una parada dentro del viaje (`trips/{id}.stops.{stopId}`).
class StopProgress {
  const StopProgress({
    this.status = StopStatus.pending,
    this.arrivedAt,
    this.leftAt,
    this.extraMinutes = 0,
    this.autoArrived = false,
  });

  final StopStatus status;
  final DateTime? arrivedAt;
  final DateTime? leftAt;
  final int extraMinutes;
  final bool autoArrived;

  bool get isFinished =>
      status == StopStatus.done || status == StopStatus.skipped;

  static StopProgress fromRaw(dynamic raw) {
    if (raw is! Map) return const StopProgress();
    final extra = raw['extraMinutes'];
    return StopProgress(
      status: StopStatus.values.firstWhere(
        (s) => s.name == raw['status'],
        orElse: () => StopStatus.pending,
      ),
      arrivedAt: _toDate(raw['arrivedAt']),
      leftAt: _toDate(raw['leftAt']),
      extraMinutes: extra is num ? extra.toInt() : 0,
      autoArrived: raw['autoArrived'] == true,
    );
  }
}

enum TripStatus { active, finished, cancelled }

/// Motivos para cancelar un viaje. El `name` es lo que se guarda en Firestore.
enum CancelReason {
  couldNotArrive('No pude llegar'),
  placeClosed('El lugar estaba cerrado'),
  weather('Clima'),
  health('Salud o cansancio'),
  safety('Problema de seguridad'),
  changeOfPlans('Cambio de planes'),
  other('Otro motivo');

  const CancelReason(this.label);
  final String label;
}

/// Un viaje en curso o terminado: `users/{uid}/trips/{tripId}`.
///
/// Solo guarda eventos (llegó, salió, +15 min, saltó, canceló). No guarda el
/// recorrido GPS, para cuidar la privacidad del usuario.
class Trip {
  const Trip({
    required this.id,
    required this.itineraryId,
    required this.itineraryTitle,
    required this.status,
    required this.stopIds,
    required this.progress,
    this.startedAt,
    this.endedAt,
    this.cancelReason,
    this.cancelNote,
  });

  final String id;
  final String itineraryId;
  final String itineraryTitle;
  final TripStatus status;

  /// Orden de las paradas al iniciar el viaje.
  final List<String> stopIds;
  final Map<String, StopProgress> progress;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final CancelReason? cancelReason;
  final String? cancelNote;

  static Trip fromSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final rawStops = data['stops'];
    final progress = <String, StopProgress>{};
    if (rawStops is Map) {
      rawStops.forEach((key, value) {
        progress[key.toString()] = StopProgress.fromRaw(value);
      });
    }
    final rawOrder = data['stopOrder'];
    return Trip(
      id: snapshot.id,
      itineraryId: data['itineraryId']?.toString() ?? '',
      itineraryTitle: data['itineraryTitle']?.toString() ?? 'Itinerario',
      status: TripStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => TripStatus.active,
      ),
      stopIds: rawOrder is List
          ? rawOrder.map((e) => e.toString()).toList()
          : const [],
      progress: progress,
      startedAt: _toDate(data['startedAt']),
      endedAt: _toDate(data['endedAt']),
      cancelReason: CancelReason.values
          .where((r) => r.name == data['cancelReason'])
          .firstOrNull,
      cancelNote: data['cancelNote']?.toString(),
    );
  }

  StopProgress progressOf(String stopId) =>
      progress[stopId] ?? const StopProgress();

  int get finishedCount =>
      stopIds.where((id) => progressOf(id).isFinished).length;

  double get fraction => stopIds.isEmpty ? 0 : finishedCount / stopIds.length;

  /// Primera parada sin terminar, en el orden del viaje.
  String? get currentStopId {
    for (final id in stopIds) {
      if (!progressOf(id).isFinished) return id;
    }
    return null;
  }
}

DateTime? _toDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}
