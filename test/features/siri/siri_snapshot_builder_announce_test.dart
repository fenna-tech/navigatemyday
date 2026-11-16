import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';

import '../../fixtures/places_fixtures.dart';
import '../../fixtures/siri_fixtures.dart';

AppSettings _settings({required bool announce}) => AppSettings.initial(
  platform: TargetPlatform.iOS,
  use24HourTime: false,
).copyWith(announceDestination: announce);

void main() {
  final now = DateTime.utc(2026, 11, 16, 8);

  final announcements = {
    SiriAnnouncementKeys.stop('a'): 'Heading to Stop a.',
    SiriAnnouncementKeys.stop('b'): 'Heading to Stop b.',
    SiriAnnouncementKeys.place('p1'): 'Heading to Home.',
    SiriAnnouncementKeys.carPlace('p1'): 'Heading to Home (car).',
  };

  SiriSnapshot build({bool announce = true, Map<String, String>? map}) =>
      buildSiriSnapshot(
        stops: [stop('a'), stop('b')],
        places: [fxSaved('p1', name: 'Home')],
        carPlaces: [fxPrivateEntry('p1', name: 'Home')],
        settings: _settings(announce: announce),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        announcements: map ?? announcements,
        now: now,
      );

  group('buildSiriSnapshot announce (M12)', () {
    test('with the setting on, maps each sentence to its entry', () {
      final s = build();

      expect(s.announce, isTrue);
      expect(s.nextStop?.announcement, 'Heading to Stop a.');
      expect(s.upcomingStops.map((x) => x.announcement), [
        'Heading to Stop a.',
        'Heading to Stop b.',
      ]);
      expect(s.places.single.announcement, 'Heading to Home.');
      expect(s.carPlaces.single.announcement, 'Heading to Home (car).');
    });

    test(
      'with the setting off, announce is false and no sentence is written',
      () {
        final s = build(announce: false);

        expect(s.announce, isFalse);
        expect(s.nextStop?.announcement, isNull);
        expect(s.upcomingStops.map((x) => x.announcement), [null, null]);
        expect(s.places.single.announcement, isNull);
        expect(s.carPlaces.single.announcement, isNull);
      },
    );

    test(
      'stop sentences are shared by nextStop and the first upcoming stop',
      () {
        final s = build();
        expect(s.nextStop?.announcement, s.upcomingStops.first.announcement);
      },
    );

    test('a missing sentence leaves announcement null, other entries keep '
        'theirs', () {
      final s = build(
        map: {SiriAnnouncementKeys.place('p1'): 'Heading to Home.'},
      );

      expect(s.nextStop?.announcement, isNull);
      expect(s.upcomingStops.every((x) => x.announcement == null), isTrue);
      expect(s.places.single.announcement, 'Heading to Home.');
      expect(s.carPlaces.single.announcement, isNull);
    });

    test('blank and whitespace sentences are written as null', () {
      final s = build(
        map: {
          SiriAnnouncementKeys.stop('a'): '',
          SiriAnnouncementKeys.place('p1'): '   ',
          SiriAnnouncementKeys.carPlace('p1'): '\n',
        },
      );

      expect(s.nextStop?.announcement, isNull);
      expect(s.places.single.announcement, isNull);
      expect(s.carPlaces.single.announcement, isNull);
    });

    test('sentences are trimmed', () {
      final s = build(
        map: {SiriAnnouncementKeys.place('p1'): '  Heading to Home.  '},
      );
      expect(s.places.single.announcement, 'Heading to Home.');
    });

    test('namespaces keep a Siri place and a CarPlay place apart', () {
      final s = build(
        map: {
          SiriAnnouncementKeys.place('p1'): 'siri',
          SiriAnnouncementKeys.carPlace('p1'): 'car',
        },
      );
      expect(s.places.single.announcement, 'siri');
      expect(s.carPlaces.single.announcement, 'car');
    });

    test('a bare id (no namespace) is not picked up', () {
      final s = build(map: {'p1': 'x', 'a': 'y'});
      expect(s.places.single.announcement, isNull);
      expect(s.carPlaces.single.announcement, isNull);
      expect(s.nextStop?.announcement, isNull);
    });

    test('with no announcements argument the snapshot has none', () {
      final s = buildSiriSnapshot(
        stops: [stop('a')],
        places: [fxSaved('p1')],
        settings: _settings(announce: true),
        directionsUri: fakeUri,
        now: now,
      );
      expect(s.announce, isTrue);
      expect(s.nextStop?.announcement, isNull);
      expect(s.places.single.announcement, isNull);
    });

    test('JSON writes announce always and announcement as explicit null when '
        'off', () {
      final json = build(announce: false).toContractJson();
      expect(json['announce'], isFalse);
      expect((json['nextStop'] as Map)['announcement'], isNull);
      expect((json['nextStop'] as Map).containsKey('announcement'), isTrue);
    });
  });
}
