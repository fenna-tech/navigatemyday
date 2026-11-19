import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';

// The Announce destination fields of the Siri/CarPlay snapshot (M12).
// Contract: docs/integrations/siri.md ("Announce destination").
void main() {
  final updatedAt = DateTime.utc(2026, 11, 16, 8);

  const stop = SiriStop(title: 'Dentist', address: '1 Main St', url: 'u');
  const place = SiriPlace(id: 'p1', name: 'Home', address: '2 Oak', url: 'u');
  const carStop = SiriCarStop(
    title: 'Dentist',
    address: '1 Main St',
    timeLabel: '09:30',
    carUrl: 'c',
  );
  const carPlace = SiriCarPlace(id: 'p1', name: 'Home', carUrl: 'c');

  SiriSnapshot snapshot({
    bool announce = false,
    SiriStop? nextStop = stop,
    List<SiriPlace> places = const [place],
    List<SiriCarStop> upcoming = const [carStop],
    List<SiriCarPlace> carPlaces = const [carPlace],
  }) => SiriSnapshot(
    updatedAt: updatedAt,
    mapsApp: 'appleMaps',
    announce: announce,
    nextStop: nextStop,
    places: places,
    upcomingStops: upcoming,
    carPlaces: carPlaces,
  );

  Map<String, dynamic> first(Object? list) =>
      (list! as List).first as Map<String, dynamic>;

  group('SiriSnapshot announce key', () {
    test('is always written, false by default', () {
      final json = snapshot().toContractJson();
      expect(json.containsKey('announce'), isTrue);
      expect(json['announce'], isFalse);
    });

    test('is true when the setting is on', () {
      expect(snapshot(announce: true).toContractJson()['announce'], isTrue);
    });

    test('is written even for an empty snapshot', () {
      final json = snapshot(
        nextStop: null,
        places: const [],
        upcoming: const [],
        carPlaces: const [],
      ).toContractJson();
      expect(json['announce'], isFalse);
    });

    test('the snapshot version stays 1 (additive change)', () {
      expect(snapshot(announce: true).toContractJson()['version'], 1);
    });
  });

  group('announcement key on all four entry types', () {
    test('is an explicit null when absent', () {
      final json = snapshot().toContractJson();
      for (final entry in [
        json['nextStop'] as Map<String, dynamic>,
        first(json['places']),
        first(json['upcomingStops']),
        first(json['carPlaces']),
      ]) {
        expect(entry.containsKey('announcement'), isTrue);
        expect(entry['announcement'], isNull);
      }
    });

    test('carries the sentence on nextStop, places, upcomingStops and '
        'carPlaces', () {
      final json = snapshot(
        announce: true,
        nextStop: stop.copyWith(announcement: 'Heading to Dentist.'),
        places: [place.copyWith(announcement: 'Heading to Home.')],
        upcoming: [carStop.copyWith(announcement: 'Heading to Dentist.')],
        carPlaces: [carPlace.copyWith(announcement: 'Heading to Home.')],
      ).toContractJson();

      expect((json['nextStop'] as Map)['announcement'], 'Heading to Dentist.');
      expect(first(json['places'])['announcement'], 'Heading to Home.');
      expect(
        first(json['upcomingStops'])['announcement'],
        'Heading to Dentist.',
      );
      expect(first(json['carPlaces'])['announcement'], 'Heading to Home.');
    });

    test('the other entry keys are unchanged', () {
      final json = snapshot(
        announce: true,
        nextStop: stop.copyWith(announcement: 'x'),
      ).toContractJson();
      expect((json['nextStop'] as Map).keys.toSet(), {
        'title',
        'address',
        'url',
        'announcement',
        'startsAt',
        'endsAt',
      });
      expect(first(json['places']).keys.toSet(), {
        'id',
        'name',
        'address',
        'url',
        'announcement',
      });
      expect(first(json['upcomingStops']).keys.toSet(), {
        'title',
        'address',
        'timeLabel',
        'carUrl',
        'carFallbackUrl',
        'announcement',
        'startsAt',
        'endsAt',
      });
      expect(first(json['carPlaces']).keys.toSet(), {
        'id',
        'name',
        'address',
        'carUrl',
        'carFallbackUrl',
        'announcement',
      });
    });

    test('survives a JSON text round trip', () {
      final original = snapshot(
        announce: true,
        nextStop: stop.copyWith(announcement: 'Heading to Dentist.'),
        places: [place.copyWith(announcement: 'Heading to Home.')],
        upcoming: [carStop.copyWith(announcement: 'Heading to Dentist.')],
        carPlaces: [carPlace.copyWith(announcement: 'Heading to Home.')],
      );
      final decoded = SiriSnapshot.fromJson(
        jsonDecode(jsonEncode(original.toContractJson()))
            as Map<String, dynamic>,
      );
      expect(decoded, original);
    });

    test('decodes older snapshots without the new keys', () {
      final json = snapshot().toContractJson()
        ..remove('announce')
        ..['nextStop'] = (Map<String, dynamic>.from(
          snapshot().toContractJson()['nextStop'] as Map,
        )..remove('announcement'));
      final decoded = SiriSnapshot.fromJson(json);
      expect(decoded.announce, isFalse);
      expect(decoded.nextStop?.announcement, isNull);
    });
  });
}
