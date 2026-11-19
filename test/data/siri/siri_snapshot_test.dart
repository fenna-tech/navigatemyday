import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';

void main() {
  final updatedAt = DateTime.utc(2026, 11, 15, 8);

  SiriSnapshot snapshot({
    DateTime? at,
    SiriStop? nextStop,
    List<SiriPlace> places = const [],
    List<SiriCarStop>? upcomingStops,
    List<SiriCarPlace>? carPlaces,
  }) => upcomingStops == null && carPlaces == null
      ? SiriSnapshot(
          updatedAt: at ?? updatedAt,
          mapsApp: 'appleMaps',
          nextStop: nextStop,
          places: places,
        )
      : SiriSnapshot(
          updatedAt: at ?? updatedAt,
          mapsApp: 'appleMaps',
          nextStop: nextStop,
          places: places,
          upcomingStops: upcomingStops ?? const [],
          carPlaces: carPlaces ?? const [],
        );

  group('SiriSnapshot.toContractJson', () {
    test('writes exactly the contract keys and values', () {
      final json = snapshot(
        nextStop: const SiriStop(
          title: 'Dentist',
          address: '1 Main St',
          url: 'https://maps.apple.com/a',
        ),
        places: const [
          SiriPlace(
            id: 'p1',
            name: 'Home',
            address: '2 Oak Ave',
            url: 'https://maps.apple.com/b',
          ),
        ],
      ).toContractJson();

      expect(json, {
        'version': 1,
        'updatedAt': '2026-11-15T08:00:00.000Z',
        'mapsApp': 'appleMaps',
        'announce': false,
        'nextStop': {
          'title': 'Dentist',
          'address': '1 Main St',
          'url': 'https://maps.apple.com/a',
          'announcement': null,
          'startsAt': null,
          'endsAt': null,
        },
        'stops': <Object?>[],
        'places': [
          {
            'id': 'p1',
            'name': 'Home',
            'address': '2 Oak Ave',
            'url': 'https://maps.apple.com/b',
            'announcement': null,
          },
        ],
        'upcomingStops': <Object?>[],
        'carPlaces': <Object?>[],
      });
      expect(json.keys.toSet(), {
        'version',
        'updatedAt',
        'mapsApp',
        'announce',
        'nextStop',
        'stops',
        'places',
        'upcomingStops',
        'carPlaces',
      });
    });

    test('writes an explicit null nextStop when there is none', () {
      final json = snapshot().toContractJson();

      expect(json.containsKey('nextStop'), isTrue);
      expect(json['nextStop'], isNull);
      expect(json['places'], isEmpty);
    });

    test('forces a local updatedAt to UTC with a Z suffix', () {
      final local = DateTime(2026, 11, 15, 8, 30);

      final text = snapshot(at: local).toContractJson()['updatedAt'] as String;

      expect(text, endsWith('Z'));
      expect(DateTime.parse(text), local.toUtc());
    });

    test('keeps a UTC updatedAt unchanged', () {
      expect(
        snapshot().toContractJson()['updatedAt'],
        '2026-11-15T08:00:00.000Z',
      );
    });

    test('writes a null address as null and keeps the url', () {
      final json = snapshot(
        nextStop: const SiriStop(title: 'T', url: 'https://x/1'),
        places: const [SiriPlace(id: 'p', name: 'N', url: 'https://x/2')],
      ).toContractJson();

      final stop = json['nextStop'] as Map<String, dynamic>;
      final place = (json['places'] as List).single as Map<String, dynamic>;
      expect(stop['address'], isNull);
      expect(stop['url'], 'https://x/1');
      expect(place['address'], isNull);
      expect(place['url'], 'https://x/2');
    });

    test('encodes to JSON text with nested objects, not instances', () {
      final text = jsonEncode(
        snapshot(
          nextStop: const SiriStop(title: 'T', url: 'u'),
          places: const [SiriPlace(id: 'p', name: 'N', url: 'u')],
        ).toContractJson(),
      );

      final decoded = jsonDecode(text) as Map<String, dynamic>;
      expect((decoded['nextStop'] as Map)['title'], 'T');
      expect(decoded['version'], SiriSnapshot.currentVersion);
    });

    test('round-trips through fromJson', () {
      final original = snapshot(
        nextStop: const SiriStop(title: 'T', address: 'A', url: 'u'),
        places: const [SiriPlace(id: 'p', name: 'N', address: 'A', url: 'u')],
      );

      final back = SiriSnapshot.fromJson(
        jsonDecode(jsonEncode(original.toContractJson()))
            as Map<String, dynamic>,
      );

      expect(back, original);
    });
  });
  group('SiriSnapshot CarPlay fields (M10)', () {
    const carStop = SiriCarStop(
      title: 'Dentist',
      address: '1 Main St',
      timeLabel: '09:30',
      carUrl: 'comgooglemaps://?daddr=1%20Main%20St&directionsmode=driving',
      carFallbackUrl: 'https://maps.apple.com/directions?destination=x',
    );
    const carPlace = SiriCarPlace(
      id: 'p1',
      name: 'Home',
      address: '2 Oak Ave',
      carUrl: 'https://maps.apple.com/directions?destination=y',
    );

    test('defaults upcomingStops and carPlaces to empty lists', () {
      final s = snapshot();

      expect(s.upcomingStops, isEmpty);
      expect(s.carPlaces, isEmpty);
    });

    test('writes upcomingStops and carPlaces with the Swift key names', () {
      final json = snapshot(
        upcomingStops: const [carStop],
        carPlaces: const [carPlace],
      ).toContractJson();

      expect(json['upcomingStops'], [
        {
          'title': 'Dentist',
          'address': '1 Main St',
          'timeLabel': '09:30',
          'carUrl':
              'comgooglemaps://?daddr=1%20Main%20St&directionsmode=driving',
          'carFallbackUrl': 'https://maps.apple.com/directions?destination=x',
          'announcement': null,
          'startsAt': null,
          'endsAt': null,
        },
      ]);
      expect(json['carPlaces'], [
        {
          'id': 'p1',
          'name': 'Home',
          'address': '2 Oak Ave',
          'carUrl': 'https://maps.apple.com/directions?destination=y',
          'carFallbackUrl': null,
          'announcement': null,
        },
      ]);
    });

    test('writes carFallbackUrl as an explicit null when there is none', () {
      final json = snapshot(
        upcomingStops: const [
          SiriCarStop(title: 'T', timeLabel: '9:00 AM', carUrl: 'u'),
        ],
        carPlaces: const [carPlace],
      ).toContractJson();

      final stop = (json['upcomingStops'] as List).single as Map;
      final place = (json['carPlaces'] as List).single as Map;
      expect(stop.containsKey('carFallbackUrl'), isTrue);
      expect(stop['carFallbackUrl'], isNull);
      expect(place.containsKey('carFallbackUrl'), isTrue);
      expect(place['carFallbackUrl'], isNull);
    });

    test('keeps address optional (null when absent) on car entries', () {
      final json = snapshot(
        upcomingStops: const [
          SiriCarStop(title: 'T', timeLabel: '09:00', carUrl: 'u'),
        ],
        carPlaces: const [SiriCarPlace(id: 'p', name: 'N', carUrl: 'u')],
      ).toContractJson();

      final stop = (json['upcomingStops'] as List).single as Map;
      final place = (json['carPlaces'] as List).single as Map;
      expect(stop.keys.toSet(), {
        'title',
        'address',
        'timeLabel',
        'carUrl',
        'carFallbackUrl',
        'announcement',
        'startsAt',
        'endsAt',
      });
      expect(place.keys.toSet(), {
        'id',
        'name',
        'address',
        'carUrl',
        'carFallbackUrl',
        'announcement',
      });
      expect(stop['address'], isNull);
      expect(place['address'], isNull);
    });

    test('the top-level keys are the contract keys, including car lists', () {
      final json = snapshot().toContractJson();

      expect(json.keys.toSet(), {
        'version',
        'updatedAt',
        'mapsApp',
        'announce',
        'nextStop',
        'stops',
        'places',
        'upcomingStops',
        'carPlaces',
      });
      expect(json['upcomingStops'], isEmpty);
      expect(json['carPlaces'], isEmpty);
    });

    test('encodes to JSON text with nested objects, not instances', () {
      final text = jsonEncode(
        snapshot(
          upcomingStops: const [carStop],
          carPlaces: const [carPlace],
        ).toContractJson(),
      );

      final decoded = jsonDecode(text) as Map<String, dynamic>;
      expect((decoded['upcomingStops'] as List).single['timeLabel'], '09:30');
      expect((decoded['carPlaces'] as List).single['carUrl'], isNotEmpty);
    });

    test('round-trips through fromJson', () {
      final original = snapshot(
        upcomingStops: const [carStop],
        carPlaces: const [carPlace],
      );

      final back = SiriSnapshot.fromJson(
        jsonDecode(jsonEncode(original.toContractJson()))
            as Map<String, dynamic>,
      );

      expect(back, original);
    });

    test('decodes a snapshot written before M10 (no car keys) to empty', () {
      final json = snapshot().toContractJson()
        ..remove('upcomingStops')
        ..remove('carPlaces');

      final back = SiriSnapshot.fromJson(json);

      expect(back.upcomingStops, isEmpty);
      expect(back.carPlaces, isEmpty);
    });
  });

  group('B12 times and stops', () {
    // Local times on purpose: the contract writes every instant as UTC `Z`.
    final localStart = DateTime(2026, 11, 18, 13, 30);
    final localEnd = DateTime(2026, 11, 18, 14, 30);

    final timed = SiriSnapshot(
      updatedAt: updatedAt,
      mapsApp: 'appleMaps',
      nextStop: SiriStop(
        title: 'Next',
        url: 'https://x/next',
        startsAt: localStart,
        endsAt: localEnd,
      ),
      stops: [
        SiriStop(
          title: 'Next',
          url: 'https://x/next',
          startsAt: localStart,
          endsAt: localEnd,
        ),
        SiriStop(
          title: 'Later',
          url: 'https://x/later',
          startsAt: localEnd,
          endsAt: localEnd.add(const Duration(hours: 1)),
        ),
      ],
      places: const [],
      upcomingStops: [
        SiriCarStop(
          title: 'Next',
          timeLabel: '1:30 PM',
          carUrl: 'car://next',
          startsAt: localStart,
          endsAt: localEnd,
        ),
      ],
    );

    void expectUtcZ(Object? text, DateTime at) {
      expect(text, isA<String>());
      expect(text as String, endsWith('Z'));
      expect(DateTime.parse(text), at.toUtc());
    }

    test('B12-R1a: every startsAt/endsAt in nextStop, stops and upcomingStops '
        'is the UTC instant with a Z suffix', () {
      final json = timed.toContractJson();
      final next = json['nextStop'] as Map<String, dynamic>;
      final stops = (json['stops'] as List).cast<Map<String, dynamic>>();
      final upcoming = (json['upcomingStops'] as List)
          .cast<Map<String, dynamic>>();

      expectUtcZ(next['startsAt'], localStart);
      expectUtcZ(next['endsAt'], localEnd);
      expect(stops, hasLength(2));
      expectUtcZ(stops[0]['startsAt'], localStart);
      expectUtcZ(stops[0]['endsAt'], localEnd);
      expectUtcZ(stops[1]['startsAt'], localEnd);
      expect(upcoming, hasLength(1));
      expectUtcZ(upcoming.single['startsAt'], localStart);
      expectUtcZ(upcoming.single['endsAt'], localEnd);
    });

    test('B12-R1a: the update has version 1, a UTC updatedAt and exactly the '
        'five contract keys', () {
      final json = SiriStopsUpdate(
        version: 1,
        updatedAt: localStart,
        nextStop: timed.nextStop,
        stops: timed.stops,
        upcomingStops: timed.upcomingStops,
      ).toContractJson();

      expect(json.keys.toSet(), {
        'version',
        'updatedAt',
        'nextStop',
        'stops',
        'upcomingStops',
      });
      expect(json['version'], 1);
      expectUtcZ(json['updatedAt'], localStart);
      expectUtcZ(
        (json['stops'] as List).cast<Map<String, dynamic>>().first['endsAt'],
        localEnd,
      );
      expect(json.containsKey('places'), isFalse);
      expect(json.containsKey('carPlaces'), isFalse);
    });

    test('B12-R1a: the snapshot always writes stops ([] when none) and an '
        'explicit null nextStop, and null times stay null', () {
      final empty = snapshot().toContractJson();
      expect(empty.containsKey('stops'), isTrue);
      expect(empty['stops'], isEmpty);
      expect(empty.containsKey('nextStop'), isTrue);
      expect(empty['nextStop'], isNull);

      final untimed = snapshot(
        nextStop: const SiriStop(title: 'T', url: 'https://x/1'),
      ).toContractJson();
      final stop = untimed['nextStop'] as Map<String, dynamic>;
      expect(stop.containsKey('startsAt'), isTrue);
      expect(stop['startsAt'], isNull);
      expect(stop.containsKey('endsAt'), isTrue);
      expect(stop['endsAt'], isNull);
    });

    test('B12-R1a: the times and stops round-trip through fromJson', () {
      final back = SiriSnapshot.fromJson(
        jsonDecode(jsonEncode(timed.toContractJson())) as Map<String, dynamic>,
      );

      expect(back.nextStop!.startsAt, localStart.toUtc());
      expect(back.nextStop!.endsAt, localEnd.toUtc());
      expect(back.stops, hasLength(2));
      expect(back.stops.first.title, 'Next');
      expect(back.upcomingStops.single.endsAt, localEnd.toUtc());
    });
  });
}
