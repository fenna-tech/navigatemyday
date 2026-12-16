import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/fakes/fake_destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/announce/announced_directions.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/override_utils.dart';

class _ThrowingLauncher implements MapsLauncher {
  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
    bool autoStart = false,
    String? googlePlaceId,
  }) => throw StateError('no maps');
}

/// Records the order of speech and maps hand-offs in one list.
class _OrderedLauncher implements MapsLauncher {
  _OrderedLauncher(this.log);
  final List<String> log;

  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
    bool autoStart = false,
    String? googlePlaceId,
  }) async {
    log.add('open:$address');
    return true;
  }
}

class _LoggingAnnouncer extends FakeDestinationAnnouncer {
  _LoggingAnnouncer(this.log);
  final List<String> log;

  @override
  Future<void> announce(String text) {
    log.add('say:$text');
    return super.announce(text);
  }
}

void main() {
  final l10n = fxL10n();
  const full = '123 Main St, Springfield, IL 62704, USA';
  const dentist = EventAnnounceTarget('Dentist', full);

  late FakeDestinationAnnouncer announcer;
  late FakeMapsLauncher maps;
  late FakeAddressGeocoder geocoder;
  late AnnouncedDirections directions;

  AppSettings on() => fxDemoSettings().copyWith(announceDestination: true);
  AppSettings off() => fxDemoSettings().copyWith(announceDestination: false);

  setUp(() {
    announcer = FakeDestinationAnnouncer();
    maps = FakeMapsLauncher();
    geocoder = FakeAddressGeocoder();
    directions = AnnouncedDirections(announcer, maps, geocoder);
  });

  Future<AnnouncedOpenResult> open(
    AnnouncedDirections d, {
    AnnounceTarget target = dentist,
    String address = full,
    TravelMode mode = TravelMode.driving,
    AppSettings? settings,
  }) => d.open(
    target: target,
    address: address,
    mode: mode,
    settings: settings ?? on(),
    l10n: l10n,
  );

  Future<void> pump() => Future<void>.delayed(const Duration(milliseconds: 5));

  group('AnnouncedDirections.open with the setting off', () {
    test('opens maps without speaking or geocoding', () async {
      final result = await open(directions, settings: off());

      expect(result, AnnouncedOpenResult.opened);
      expect(announcer.spoken, isEmpty);
      expect(geocoder.forwardCalls, isEmpty);
      expect(geocoder.reverseCalls, isEmpty);
      expect(maps.calls, hasLength(1));
    });

    test('does not speak for a place either', () async {
      await open(
        directions,
        target: const PlaceAnnounceTarget('Home'),
        settings: off(),
      );
      expect(announcer.spoken, isEmpty);
    });
  });

  group('AnnouncedDirections.open with the setting on', () {
    test('speaks the built sentence, then opens maps', () async {
      final log = <String>[];
      final d = AnnouncedDirections(
        _LoggingAnnouncer(log),
        _OrderedLauncher(log),
        geocoder,
      );

      final result = await open(d);

      expect(result, AnnouncedOpenResult.opened);
      expect(log, [
        'say:Heading to Dentist, at 1 23 Main Street, Springfield.',
        'open:$full',
      ]);
    });

    test('waits for the speech to finish before opening maps', () async {
      announcer.gated = true;
      final future = open(directions);
      await pump();

      expect(announcer.spoken, hasLength(1));
      expect(maps.calls, isEmpty, reason: 'still speaking');

      announcer.release();
      expect(await future, AnnouncedOpenResult.opened);
      expect(maps.calls, hasLength(1));
    });

    test('a place says its name only and does not geocode', () async {
      final result = await open(
        directions,
        target: const PlaceAnnounceTarget('Home'),
        address: '742 Evergreen Ter',
      );
      expect(result, AnnouncedOpenResult.opened);
      expect(announcer.spoken, ['Heading to Home.']);
      expect(geocoder.forwardCalls, isEmpty);
    });

    test('uses the geocoder for event text', () async {
      geocoder = FakeAddressGeocoder(
        forwardResults: {
          full.toLowerCase(): fxVancouver.copyWith(
            streetNumber: '123',
            street: 'Main Street',
            city: 'Springfield',
          ),
        },
      );
      directions = AnnouncedDirections(announcer, maps, geocoder);
      await open(directions);
      expect(geocoder.forwardCalls, [full]);
      expect(announcer.spoken.single, contains('Springfield'));
    });

    test('an empty sentence is not spoken but maps still opens', () async {
      final result = await open(
        directions,
        target: const PlaceAnnounceTarget('  '),
        address: '742 Evergreen Ter',
      );
      expect(result, AnnouncedOpenResult.opened);
      expect(announcer.spoken, isEmpty);
      expect(maps.calls, hasLength(1));
    });

    test(
      'a failing geocoder still speaks (text fallback) and opens maps',
      () async {
        geocoder.throwOnLookup = true;
        final result = await open(directions);
        expect(result, AnnouncedOpenResult.opened);
        expect(announcer.spoken, [
          'Heading to Dentist, at 1 23 Main Street, Springfield.',
        ]);
      },
    );
  });

  group('AnnouncedDirections.open hands the maps app the raw address', () {
    test('unchanged, with the mode and the preferred maps app', () async {
      const raw = '  123 Main St, Apt 4B, Springfield, IL 62704, USA ';
      final settings = on().copyWith(mapsApp: MapsAppPreference.googleMaps);
      await open(
        directions,
        address: raw,
        mode: TravelMode.transit,
        settings: settings,
      );

      expect(maps.calls, [(address: raw, mode: TravelMode.transit)]);
      expect(maps.apps, [MapsAppPreference.googleMaps]);
      // The spoken text is rewritten; the hand-off is not.
      expect(announcer.spoken.single, isNot(contains('St,')));
    });

    test('also with the setting off', () async {
      const raw = '5 Oak Ave';
      await open(directions, address: raw, settings: off());
      expect(maps.calls.single.address, raw);
    });
  });

  group(
    'S-R48 (B11-R6): AnnouncedDirections.open passes the auto-start setting',
    () {
      test('S-R48 (B11-R6): autoStartNavigation true reaches the launcher as autoStart '
          'true', () async {
        await open(
          directions,
          settings: on().copyWith(autoStartNavigation: true),
        );
        expect(maps.autoStarts, [true]);
        expect(maps.calls, hasLength(1));
      });

      test('S-R48 (B11-R6): autoStartNavigation false reaches the launcher as autoStart '
          'false, with the setting off too', () async {
        await open(
          directions,
          settings: off().copyWith(autoStartNavigation: false),
        );
        expect(maps.autoStarts, [false]);
        expect(maps.calls, hasLength(1));
      });

      test(
        'S-R48 (B11-R6): FakeMapsLauncher records autoStart false when none is '
        'passed',
        () async {
          final fake = FakeMapsLauncher();
          await fake.openDirections(address: 'A', mode: TravelMode.walking);
          expect(fake.autoStarts, [false]);
        },
      );
    },
  );

  group('AnnouncedDirections.open failures', () {
    test('a launcher that returns false is failed', () async {
      maps.result = false;
      expect(await open(directions), AnnouncedOpenResult.failed);
      expect(announcer.spoken, hasLength(1));
    });

    test('a launcher that throws is failed, never an exception', () async {
      final d = AnnouncedDirections(announcer, _ThrowingLauncher(), geocoder);
      expect(await open(d), AnnouncedOpenResult.failed);
    });

    test('a failure with the setting off is failed too', () async {
      maps.result = false;
      expect(
        await open(directions, settings: off()),
        AnnouncedOpenResult.failed,
      );
    });

    test('a failure releases the single-flight lock', () async {
      maps.result = false;
      expect(await open(directions), AnnouncedOpenResult.failed);
      maps.result = true;
      expect(await open(directions), AnnouncedOpenResult.opened);

      final d = AnnouncedDirections(announcer, _ThrowingLauncher(), geocoder);
      expect(await open(d), AnnouncedOpenResult.failed);
      expect(await open(d), AnnouncedOpenResult.failed);
    });
  });

  group('AnnouncedDirections.open is single-flight', () {
    test(
      'a second call during an announcement is busy and does nothing',
      () async {
        announcer.gated = true;
        final first = open(directions);
        await pump();

        final second = await open(
          directions,
          target: const PlaceAnnounceTarget('Gym'),
          address: '200 Fitness Way',
        );

        expect(second, AnnouncedOpenResult.busy);
        expect(announcer.spoken, hasLength(1));
        expect(maps.calls, isEmpty);

        announcer.release();
        expect(await first, AnnouncedOpenResult.opened);
        expect(maps.calls, hasLength(1));
        expect(maps.calls.single.address, full);
      },
    );

    test('is busy during the geocoding wait too', () async {
      geocoder.delay = const Duration(milliseconds: 60);
      final first = open(directions);
      await pump();
      expect(await open(directions), AnnouncedOpenResult.busy);
      expect(await first, AnnouncedOpenResult.opened);
      expect(maps.calls, hasLength(1));
    });

    test('with the setting off the lock still covers the launcher', () async {
      final gate = Completer<bool>();
      final d = AnnouncedDirections(
        announcer,
        _GatedLauncher(gate.future),
        geocoder,
      );
      final first = open(d, settings: off());
      await pump();
      expect(await open(d, settings: off()), AnnouncedOpenResult.busy);
      gate.complete(true);
      expect(await first, AnnouncedOpenResult.opened);
    });

    test('is free again after a call finishes', () async {
      expect(await open(directions), AnnouncedOpenResult.opened);
      expect(await open(directions), AnnouncedOpenResult.opened);
      expect(maps.calls, hasLength(2));
    });
  });

  group('announcedDirectionsProvider', () {
    test('wires the announcer, maps launcher and geocoder providers', () async {
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          ...fxAnnounceOverrides(announcer: announcer, geocoder: geocoder),
          mapsLauncherProvider.overrideWithValue(maps),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);

      final result = await open(
        container.read(announcedDirectionsProvider),
        target: const PlaceAnnounceTarget('Home'),
        address: '742 Evergreen Ter',
      );

      expect(result, AnnouncedOpenResult.opened);
      expect(announcer.spoken, ['Heading to Home.']);
      expect(maps.calls.single.address, '742 Evergreen Ter');
    });
  });
}

class _GatedLauncher implements MapsLauncher {
  _GatedLauncher(this.gate);
  final Future<bool> gate;

  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
    bool autoStart = false,
    String? googlePlaceId,
  }) => gate;
}
