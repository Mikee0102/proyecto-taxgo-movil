import 'package:flutter_test/flutter_test.dart';
import 'package:tlaxgomobil/models/trip.dart';

void main() {
  group('TripStop.fromItinerary', () {
    test('lee id, lugar, notas y hora con el formato de la PWA', () {
      final stops = TripStop.fromItinerary({
        'days': [
          {
            'activities': [
              {
                'id': 'kabc1',
                'title': 'Catedral',
                'time': '10:00',
                'duration_minutes': 45,
                'notes': 'Llega temprano',
                'place': {
                  'id': 'p1',
                  'name': 'Catedral de Tlaxcala',
                  'lat': 19.31,
                  'lon': -98.24,
                  'category': 'church',
                  'municipality': 'Tlaxcala',
                },
              },
            ],
          },
        ],
      });

      expect(stops, hasLength(1));
      final stop = stops.single;
      expect(stop.id, 'kabc1');
      expect(stop.time, '10:00');
      expect(stop.durationMinutes, 45);
      expect(stop.notes, 'Llega temprano');
      expect(stop.place?.lat, 19.31);
      expect(stop.place?.label, 'Catedral de Tlaxcala · Tlaxcala');
    });

    test('usa la posición como id en itinerarios antiguos', () {
      final stops = TripStop.fromItinerary({
        'days': [
          {
            'activities': [
              {'title': 'A'},
            ],
          },
          {
            'activities': [
              {'title': 'B', 'start_time': '12:30'},
              {'title': ''},
            ],
          },
        ],
      });

      expect(stops.map((s) => s.id), ['d0-a0', 'd1-a0', 'd1-a1']);
      expect(stops[1].time, '12:30');
      expect(stops[2].title, 'Parada 2');
      expect(stops[0].durationMinutes, 60);
      expect(stops[0].place, isNull);
    });

    test('ignora un lugar sin coordenadas', () {
      expect(TripPlace.fromRaw({'name': 'X'}), isNull);
    });
  });

  test('StopProgress lee estado y minutos extra', () {
    final progress = StopProgress.fromRaw({
      'status': 'arrived',
      'arrivedAt': '2026-12-05T20:00:00.000Z',
      'extraMinutes': 15,
    });
    expect(progress.status, StopStatus.arrived);
    expect(progress.extraMinutes, 15);
    expect(progress.arrivedAt, DateTime.utc(2026, 12, 5, 20));
    expect(progress.isFinished, isFalse);
  });
}
