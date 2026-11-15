import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

void main() {
  const address = '1 Main St, Apt #2 & Co';
  const encoded = '1%20Main%20St%2C%20Apt%20%232%20%26%20Co';

  group('URL building', () {
    test('Google: every mode, encoded, no origin or auto-start', () {
      const expected = {
        TravelMode.driving: 'driving',
        TravelMode.walking: 'walking',
        TravelMode.transit: 'transit',
        TravelMode.cycling: 'bicycling',
      };
      expected.forEach((mode, value) {
        expect(
          googleDirectionsUri(address, mode).toString(),
          'https://www.google.com/maps/dir/?api=1&destination=$encoded'
          '&travelmode=$value',
        );
      });
    });

    test('Apple: every mode, encoded', () {
      for (final mode in TravelMode.values) {
        expect(
          appleDirectionsUri(address, mode).toString(),
          'https://maps.apple.com/directions?destination=$encoded'
          '&mode=${mode.name}',
        );
      }
    });

    test('Apple legacy: flags per mode, cycling omits dirflg', () {
      const flags = {
        TravelMode.driving: '&dirflg=d',
        TravelMode.walking: '&dirflg=w',
        TravelMode.transit: '&dirflg=r',
        TravelMode.cycling: '',
      };
      flags.forEach((mode, flag) {
        expect(
          appleLegacyDirectionsUri(address, mode).toString(),
          'https://maps.apple.com/?daddr=$encoded$flag',
        );
      });
    });

    test('iOS version detection', () {
      expect(supportsUnifiedMapsUrls('Version 18.4 (Build 22E240)'), isTrue);
      expect(supportsUnifiedMapsUrls('Version 19.0'), isTrue);
      expect(supportsUnifiedMapsUrls('18.10'), isTrue);
      expect(supportsUnifiedMapsUrls('Version 18.3.2 (Build 1)'), isFalse);
      expect(supportsUnifiedMapsUrls('Version 17.4 (Build 21E213)'), isFalse);
      expect(supportsUnifiedMapsUrls('15.0'), isFalse);
      expect(supportsUnifiedMapsUrls('garbage'), isFalse);
      expect(supportsUnifiedMapsUrls(''), isFalse);
    });

    test('geo fallback', () {
      expect(geoUri(address).toString(), 'geo:0,0?q=$encoded');
    });

    test('address round-trips through query parsing', () {
      final uri = googleDirectionsUri(address, TravelMode.driving);
      expect(uri.queryParameters['destination'], address);
    });
  });

  group('UrlMapsLauncher', () {
    late List<Uri> launched;

    UrlMapsLauncher make(
      TargetPlatform platform,
      Future<bool> Function(Uri) launch, {
      String osVersion = 'Version 18.4 (Build 1)',
    }) => UrlMapsLauncher(
      platform: platform,
      osVersion: osVersion,
      launch: (uri) {
        launched.add(uri);
        return launch(uri);
      },
    );

    setUp(() => launched = []);

    test('iOS opens Apple Maps only', () async {
      final l = make(TargetPlatform.iOS, (_) async => true);
      expect(
        await l.openDirections(address: address, mode: TravelMode.walking),
        isTrue,
      );
      expect(launched, [appleDirectionsUri(address, TravelMode.walking)]);
    });

    test('iOS below 18.4 uses the legacy URL', () async {
      final l = make(
        TargetPlatform.iOS,
        (_) async => true,
        osVersion: 'Version 17.4 (Build 21E213)',
      );
      await l.openDirections(address: address, mode: TravelMode.transit);
      expect(launched, [appleLegacyDirectionsUri(address, TravelMode.transit)]);
    });

    test('iOS with unparseable version uses the legacy URL', () async {
      final l = make(TargetPlatform.iOS, (_) async => true, osVersion: '???');
      await l.openDirections(address: address, mode: TravelMode.driving);
      expect(launched, [appleLegacyDirectionsUri(address, TravelMode.driving)]);
    });

    test('iOS does not fall back when launch fails', () async {
      final l = make(TargetPlatform.iOS, (_) async => false);
      expect(
        await l.openDirections(address: address, mode: TravelMode.driving),
        isFalse,
      );
      expect(launched, hasLength(1));
    });

    test('Android opens Google Maps', () async {
      final l = make(TargetPlatform.android, (_) async => true);
      expect(
        await l.openDirections(address: address, mode: TravelMode.cycling),
        isTrue,
      );
      expect(launched, [googleDirectionsUri(address, TravelMode.cycling)]);
    });

    test('Android falls back to geo when https returns false', () async {
      final l = make(
        TargetPlatform.android,
        (uri) async => uri.scheme == 'geo',
      );
      expect(
        await l.openDirections(address: address, mode: TravelMode.driving),
        isTrue,
      );
      expect(launched.map((u) => u.scheme), ['https', 'geo']);
    });

    test('Android falls back to geo when https throws', () async {
      final l = make(TargetPlatform.android, (uri) async {
        if (uri.scheme == 'https') throw StateError('no handler');
        return true;
      });
      expect(
        await l.openDirections(address: address, mode: TravelMode.driving),
        isTrue,
      );
    });

    test('Android returns false when both fail', () async {
      final l = make(TargetPlatform.android, (_) async => false);
      expect(
        await l.openDirections(address: address, mode: TravelMode.driving),
        isFalse,
      );
      expect(launched, hasLength(2));
    });

    test('other platforms use Google, no geo fallback', () async {
      final l = make(TargetPlatform.linux, (_) async => false);
      expect(
        await l.openDirections(address: address, mode: TravelMode.transit),
        isFalse,
      );
      expect(launched, [googleDirectionsUri(address, TravelMode.transit)]);
    });

    test('throwing launcher yields false, never throws', () async {
      final l = make(TargetPlatform.iOS, (_) async => throw StateError('x'));
      expect(
        await l.openDirections(address: address, mode: TravelMode.driving),
        isFalse,
      );
    });

    test('blank address is not launched', () async {
      final l = make(TargetPlatform.iOS, (_) async => true);
      expect(
        await l.openDirections(address: '  ', mode: TravelMode.driving),
        isFalse,
      );
      expect(launched, isEmpty);
    });
  });

  group('FakeMapsLauncher', () {
    test('records calls and returns the settable result', () async {
      final fake = FakeMapsLauncher();
      expect(
        await fake.openDirections(address: 'A', mode: TravelMode.walking),
        isTrue,
      );
      fake.result = false;
      expect(
        await fake.openDirections(address: 'B', mode: TravelMode.transit),
        isFalse,
      );
      expect(fake.calls.map((c) => (c.address, c.mode)), [
        ('A', TravelMode.walking),
        ('B', TravelMode.transit),
      ]);
    });
  });
}
