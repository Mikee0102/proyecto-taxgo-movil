import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/trip.dart';

/// Modo viaje: guarda el progreso de un itinerario en
/// `users/{uid}/trips/{tripId}`. Las reglas actuales ya permiten que solo el
/// dueño lea y escriba ahí (`users/{uid}/{subcollection=**}`), así que no hace
/// falta cambiar `firestore.rules`.
///
/// Las fechas se guardan como texto ISO (igual que `createdAt` en el resto de
/// la app) para que funcionen sin conexión y la PWA las lea sin conversión.
class TripService {
  TripService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> _trips(String uid) =>
      _db.collection('users').doc(uid).collection('trips');

  static String _now() => DateTime.now().toUtc().toIso8601String();

  /// El viaje activo del usuario (como mucho uno), en tiempo real.
  static Stream<Trip?> watchActiveTrip() {
    final uid = _uid;
    if (uid == null) return Stream.value(null);
    return _trips(uid)
        .where('status', isEqualTo: TripStatus.active.name)
        .limit(1)
        .snapshots()
        .map((s) => s.docs.isEmpty ? null : Trip.fromSnapshot(s.docs.first));
  }

  static Stream<Trip?> watchTrip(String tripId) {
    final uid = _uid;
    if (uid == null) return Stream.value(null);
    return _trips(uid)
        .doc(tripId)
        .snapshots()
        .map((s) => s.exists ? Trip.fromSnapshot(s) : null);
  }

  static Future<Trip?> getActiveTrip() async {
    final uid = _uid;
    if (uid == null) return null;
    final snapshot = await _trips(
      uid,
    ).where('status', isEqualTo: TripStatus.active.name).limit(1).get();
    return snapshot.docs.isEmpty
        ? null
        : Trip.fromSnapshot(snapshot.docs.first);
  }

  /// Crea el viaje y devuelve su id. No espera al servidor: sin conexión el
  /// documento se guarda en la caché local y se sube al recuperar la red.
  static String startTrip({
    required String itineraryId,
    required String itineraryTitle,
    required List<TripStop> stops,
  }) {
    final uid = _uid;
    if (uid == null) throw StateError('Inicia sesión para empezar un viaje.');

    final ref = _trips(uid).doc();
    ref.set({
      'itineraryId': itineraryId,
      'itineraryTitle': itineraryTitle,
      'status': TripStatus.active.name,
      'stopOrder': stops.map((s) => s.id).toList(),
      'stops': {
        for (final stop in stops) stop.id: {'status': StopStatus.pending.name},
      },
      'startedAt': _now(),
      'updatedAt': _now(),
      'source': 'mobile',
    });
    return ref.id;
  }

  static Future<void> _update(String tripId, Map<Object, Object?> data) {
    final uid = _uid;
    if (uid == null) {
      return Future.error(StateError('Inicia sesión para continuar.'));
    }
    return _trips(uid).doc(tripId).update({...data, 'updatedAt': _now()});
  }

  static FieldPath _stopField(String stopId, String field) =>
      FieldPath(['stops', stopId, field]);

  static Future<void> markArrived(
    String tripId,
    String stopId, {
    bool auto = false,
  }) {
    return _update(tripId, {
      _stopField(stopId, 'status'): StopStatus.arrived.name,
      _stopField(stopId, 'arrivedAt'): _now(),
      _stopField(stopId, 'autoArrived'): auto,
    });
  }

  /// Termina la parada actual. Si nunca se marcó la llegada, se guarda la
  /// misma hora como llegada para no dejar huecos en el resumen.
  static Future<void> markDone(
    String tripId,
    String stopId, {
    required bool hadArrived,
  }) {
    final now = _now();
    return _update(tripId, {
      _stopField(stopId, 'status'): StopStatus.done.name,
      _stopField(stopId, 'leftAt'): now,
      if (!hadArrived) _stopField(stopId, 'arrivedAt'): now,
    });
  }

  static Future<void> skip(String tripId, String stopId) {
    return _update(tripId, {
      _stopField(stopId, 'status'): StopStatus.skipped.name,
      _stopField(stopId, 'leftAt'): _now(),
    });
  }

  /// Vuelve a dejar pendiente una parada (por si se saltó por error).
  static Future<void> reopen(String tripId, String stopId) {
    return _update(tripId, {
      _stopField(stopId, 'status'): StopStatus.pending.name,
      _stopField(stopId, 'leftAt'): FieldValue.delete(),
    });
  }

  static Future<void> extend(String tripId, String stopId, int minutes) {
    return _update(tripId, {
      _stopField(stopId, 'extraMinutes'): FieldValue.increment(minutes),
    });
  }

  static Future<void> finish(String tripId) {
    return _update(tripId, {
      'status': TripStatus.finished.name,
      'endedAt': _now(),
    });
  }

  static Future<void> cancel(
    String tripId, {
    required CancelReason reason,
    String? note,
  }) {
    final cleanNote = note?.trim();
    return _update(tripId, {
      'status': TripStatus.cancelled.name,
      'endedAt': _now(),
      'cancelReason': reason.name,
      if (cleanNote != null && cleanNote.isNotEmpty) 'cancelNote': cleanNote,
    });
  }
}
