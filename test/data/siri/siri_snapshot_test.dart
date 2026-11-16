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
        },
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
}
