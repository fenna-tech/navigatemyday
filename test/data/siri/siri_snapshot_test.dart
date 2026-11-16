import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';

void main() {
  final updatedAt = DateTime.utc(2026, 11, 15, 8);

  SiriSnapshot snapshot({
    DateTime? at,
    SiriStop? nextStop,
    List<SiriPlace> places = const [],
  }) => SiriSnapshot(
    updatedAt: at ?? updatedAt,
    mapsApp: 'appleMaps',
    nextStop: nextStop,
    places: places,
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
        'nextStop': {
          'title': 'Dentist',
          'address': '1 Main St',
          'url': 'https://maps.apple.com/a',
        },
        'places': [
          {
            'id': 'p1',
            'name': 'Home',
            'address': '2 Oak Ave',
            'url': 'https://maps.apple.com/b',
          },
        ],
        'upcomingStops': <Object?>[],
        'carPlaces': <Object?>[],
      });
      expect(json.keys.toSet(), {
        'version',
        'updatedAt',
        'mapsApp',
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
}
