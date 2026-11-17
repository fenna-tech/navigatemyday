// Cancel and screen-reader paths of AnnouncedDirections (R10: A-3, V-DIR-4,
// V-DIR-6, V-DIR-11). Basic open, busy and failed-launch cases live in
// announced_directions_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/announce/announced_directions.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../directions/directions_test_harness.dart';

void main() {
  final l10n = fxL10n();
  const full = '123 Main St, Springfield, IL 62704, USA';
  const dentist = EventAnnounceTarget('Dentist', full);
  const sentence = 'Heading to Dentist, at 123 Main Street.';

  late FakeDestinationAnnouncer announcer;
  late FakeMapsLauncher maps;
  late GatedAddressGeocoder geocoder;
  late AnnouncedDirections directions;

  AppSettings on() => fxDemoSettings().copyWith(announceDestination: true);
  AppSettings off() => fxDemoSettings().copyWith(announceDestination: false);

  setUp(() {
    announcer = FakeDestinationAnnouncer();
    maps = FakeMapsLauncher();
    geocoder = GatedAddressGeocoder();
    directions = AnnouncedDirections(announcer, maps, geocoder);
  });

  Future<AnnouncedOpenResult> open(
    AnnouncedDirections d, {
    AppSettings? settings,
    String? sentence,
    void Function(String)? screenReaderAnnounce,
  }) => d.open(
    target: dentist,
    address: full,
    mode: TravelMode.driving,
    settings: settings ?? on(),
    l10n: l10n,
    sentence: sentence,
    screenReaderAnnounce: screenReaderAnnounce,
  );

  Future<void> pump() => Future<void>.delayed(const Duration(milliseconds: 5));

  Future<void> pumpUntil(bool Function() done) async {
    for (var i = 0; i < 50 && !done(); i++) {
      await pump();
    }
    expect(done(), isTrue, reason: 'condition not reached');
  }

  group('AnnouncedDirections.cancel', () {
    test('A1: cancel while speaking stops the speech, returns cancelled '
        'and never launches Maps', () async {
      announcer.gated = true;
      final result = open(directions, sentence: sentence);
      await pumpUntil(() => announcer.spoken.length == 1);
      expect(directions.isInFlight, isTrue);

      await directions.cancel();

      expect(await result, AnnouncedOpenResult.cancelled);
      expect(announcer.stopCount, 1);
      expect(maps.calls, isEmpty);
      expect(directions.isInFlight, isFalse);
    });

    test('A2: cancel while the sentence is still being built does not stop '
        'speech, and a late sentence is never spoken', () async {
      final result = open(directions);
      await pumpUntil(() => geocoder.forwardCalls.isNotEmpty);

      await directions.cancel();

      expect(await result, AnnouncedOpenResult.cancelled);
      expect(announcer.stopCount, 0);
      expect(announcer.spoken, isEmpty);
      expect(maps.calls, isEmpty);

      geocoder.complete(fxSpringfield);
      await pump();
      expect(announcer.spoken, isEmpty);
      expect(maps.calls, isEmpty);
      expect(announcer.stopCount, 0);
    });

    test('A3: cancel after the launch call began changes nothing, twice '
        'or after the end', () async {
      final launcher = GatedMapsLauncher();
      final d = AnnouncedDirections(announcer, launcher, geocoder);
      final result = open(d, sentence: sentence);
      await pumpUntil(() => launcher.calls.isNotEmpty);

      await d.cancel();
      await d.cancel();
      launcher.complete(true);

      expect(await result, AnnouncedOpenResult.opened);
      expect(announcer.stopCount, 0);
      expect(launcher.calls, hasLength(1));
      await expectLater(d.cancel(), completes);
      expect(d.isInFlight, isFalse);
    });
  });

  group('AnnouncedDirections.open with a screen reader', () {
    test('A4: the sentence goes to the screen reader callback, not the TTS, '
        'and Maps opens without waiting', () async {
      announcer.gated = true;
      final told = <String>[];

      final result = await open(
        directions,
        sentence: sentence,
        screenReaderAnnounce: told.add,
      );

      expect(told, [sentence]);
      expect(announcer.spoken, isEmpty);
      expect(maps.calls, hasLength(1));
      expect(result, AnnouncedOpenResult.opened);
    });

    test('A5: a throwing screen reader callback is swallowed and Maps '
        'still opens', () async {
      final result = await open(
        directions,
        sentence: sentence,
        screenReaderAnnounce: (_) => throw StateError('no channel'),
      );

      expect(result, AnnouncedOpenResult.opened);
      expect(maps.calls, hasLength(1));
    });
  });

  group('AnnouncedDirections.open sentence handling', () {
    test('A6: a given sentence is spoken as is, an empty one or the setting '
        'off announces nothing', () async {
      // (a) given sentence on the TTS path: no geocoding.
      final result = await open(directions, sentence: sentence);
      expect(result, AnnouncedOpenResult.opened);
      expect(announcer.spoken, [sentence]);
      expect(geocoder.forwardCalls, isEmpty);
      expect(maps.calls, hasLength(1));

      // (b) empty sentence with the screen reader callback.
      final told = <String>[];
      expect(
        await open(directions, sentence: '', screenReaderAnnounce: told.add),
        AnnouncedOpenResult.opened,
      );
      expect(told, isEmpty);
      expect(announcer.spoken, [sentence]);
      expect(maps.calls, hasLength(2));

      // (c) setting off with the screen reader callback.
      expect(
        await open(
          directions,
          settings: off(),
          sentence: sentence,
          screenReaderAnnounce: told.add,
        ),
        AnnouncedOpenResult.opened,
      );
      expect(told, isEmpty);
      expect(maps.calls, hasLength(3));
    });
  });

  group('AnnouncedDirections single flight', () {
    test('A7: a busy call changes nothing, and after cancel a new open '
        'runs', () async {
      announcer.gated = true;
      final first = open(directions, sentence: sentence);
      await pumpUntil(() => announcer.spoken.length == 1);

      final second = await open(directions, sentence: sentence);
      expect(second, AnnouncedOpenResult.busy);
      expect(announcer.spoken, hasLength(1));
      expect(maps.calls, isEmpty);

      await directions.cancel();
      expect(await first, AnnouncedOpenResult.cancelled);

      announcer.gated = false;
      final third = await open(directions, sentence: sentence);
      expect(third, AnnouncedOpenResult.opened);
      expect(maps.calls, hasLength(1));
    });
  });
}
