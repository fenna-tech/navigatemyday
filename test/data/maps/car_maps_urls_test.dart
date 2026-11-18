import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/maps/car_maps_urls.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

void main() {
  const unified = 'Version 18.4 (Build 22E240)';
  const legacy = 'Version 17.4 (Build 21E219)';
  const address = '1 Main St';

  String appleDriving(
    String addr,
    String osVersion, {
    bool autoStart = false,
  }) => UrlMapsLauncher(platform: TargetPlatform.iOS, osVersion: osVersion)
      .directionsUri(
        address: addr,
        mode: TravelMode.driving,
        app: MapsAppPreference.appleMaps,
        autoStart: autoStart,
      )
      .toString();

  group('CarMapsUrls.build with Google Maps', () {
    test('returns the comgooglemaps driving URL with the Apple fallback', () {
      final urls = CarMapsUrls(osVersion: unified)
          .build(address, MapsAppPreference.googleMaps)!;

      expect(
        urls.carUrl,
        'comgooglemaps://?daddr=1%20Main%20St&directionsmode=driving',
      );
      expect(urls.carFallbackUrl, appleDriving(address, unified));
    });

    test('the fallback follows the iOS version (legacy below 18.4)', () {
      final urls = CarMapsUrls(osVersion: legacy)
          .build(address, MapsAppPreference.googleMaps)!;

      expect(urls.carFallbackUrl, appleDriving(address, legacy));
      expect(urls.carFallbackUrl, contains('daddr='));
      expect(urls.carFallbackUrl, contains('dirflg=d'));
    });

    test('the Google URL does not depend on the iOS version', () {
      expect(
        CarMapsUrls(osVersion: legacy)
            .build(address, MapsAppPreference.googleMaps)!
            .carUrl,
        CarMapsUrls(osVersion: unified)
            .build(address, MapsAppPreference.googleMaps)!
            .carUrl,
      );
    });
  });

  group('CarMapsUrls.build with Apple Maps', () {
    test('returns the unified driving URL and no fallback on iOS 18.4', () {
      final urls = CarMapsUrls(osVersion: unified)
          .build(address, MapsAppPreference.appleMaps)!;

      expect(urls.carUrl, appleDriving(address, unified));
      expect(urls.carUrl, startsWith('https://maps.apple.com/directions?'));
      expect(urls.carUrl, contains('mode=driving'));
      expect(urls.carFallbackUrl, isNull);
    });

    test('returns the legacy driving URL below iOS 18.4', () {
      final urls = CarMapsUrls(osVersion: legacy)
          .build(address, MapsAppPreference.appleMaps)!;

      expect(urls.carUrl, appleDriving(address, legacy));
      expect(urls.carUrl, startsWith('https://maps.apple.com/?daddr='));
      expect(urls.carUrl, endsWith('&dirflg=d'));
      expect(urls.carFallbackUrl, isNull);
    });

    test('an unparseable iOS version uses the legacy URL', () {
      final urls = CarMapsUrls(osVersion: 'unknown')
          .build(address, MapsAppPreference.appleMaps)!;

      expect(urls.carUrl, appleDriving(address, 'unknown'));
      expect(urls.carUrl, contains('dirflg=d'));
    });

    test('without an injected version it still builds an Apple URL', () {
      final urls = CarMapsUrls().build(address, MapsAppPreference.appleMaps)!;

      expect(urls.carUrl, startsWith('https://maps.apple.com/'));
      expect(urls.carFallbackUrl, isNull);
    });
  });

  group('S-R50 (B11-R9): CarMapsUrls.build auto-start', () {
    test('S-R50 (B11-R9): Apple selected on iOS 18.4 with auto-start on has no start '
        'query param', () {
      final urls = CarMapsUrls(osVersion: unified)
          .build(address, MapsAppPreference.appleMaps, autoStart: true)!;

      expect(
        Uri.parse(urls.carUrl).queryParameters.containsKey('start'),
        isFalse,
      );
      expect(urls.carUrl, appleDriving(address, unified, autoStart: true));
      expect(urls.carFallbackUrl, isNull);
    });

    test('S-R50 (B11-R9): Apple selected on iOS 18.4 with auto-start off (false or '
        'omitted) ends with &start=0', () {
      final off = CarMapsUrls(osVersion: unified)
          .build(address, MapsAppPreference.appleMaps, autoStart: false)!;
      final omitted = CarMapsUrls(osVersion: unified)
          .build(address, MapsAppPreference.appleMaps)!;

      expect(off.carUrl, endsWith('&start=0'));
      expect(omitted.carUrl, off.carUrl);
    });

    test('S-R50 (B11-R9): Google selected on iOS 18.4 keeps the comgooglemaps carUrl '
        'for on and off; the Apple fallback follows the Apple rule', () {
      final on = CarMapsUrls(osVersion: unified)
          .build(address, MapsAppPreference.googleMaps, autoStart: true)!;
      final off = CarMapsUrls(osVersion: unified)
          .build(address, MapsAppPreference.googleMaps, autoStart: false)!;

      expect(on.carUrl, off.carUrl);
      expect(on.carUrl, CarMapsUrls.googleCarUrl(address));
      expect(on.carUrl, startsWith('comgooglemaps://'));
      expect(
        Uri.parse(on.carFallbackUrl!).queryParameters.containsKey('start'),
        isFalse,
      );
      expect(off.carFallbackUrl, endsWith('&start=0'));
    });

    test(
      'S-R49 (B11-R9): below iOS 18.4 the URLs are unchanged for on and off',
      () {
        for (final app in MapsAppPreference.values) {
          final on = CarMapsUrls(osVersion: legacy)
              .build(address, app, autoStart: true)!;
          final off = CarMapsUrls(osVersion: legacy)
              .build(address, app, autoStart: false)!;

          expect(on.carUrl, off.carUrl, reason: app.name);
          expect(on.carFallbackUrl, off.carFallbackUrl, reason: app.name);
          expect(
            Uri.parse(on.carUrl).queryParameters.containsKey('start'),
            isFalse,
            reason: app.name,
          );
        }
        expect(
          CarMapsUrls(osVersion: legacy)
              .build(address, MapsAppPreference.appleMaps, autoStart: true)!
              .carUrl,
          appleDriving(address, legacy),
        );
      },
    );
  });

  group('CarMapsUrls.build always drives', () {
    test('no URL carries another travel mode', () {
      for (final app in MapsAppPreference.values) {
        for (final os in [unified, legacy]) {
          final urls = CarMapsUrls(osVersion: os).build(address, app)!;
          for (final url in [urls.carUrl, urls.carFallbackUrl].nonNulls) {
            expect(url, isNot(contains('walking')));
            expect(url, isNot(contains('transit')));
            expect(url, isNot(contains('cycling')));
            expect(url, isNot(contains('bicycling')));
            expect(url, isNot(contains('dirflg=w')));
            expect(url, isNot(contains('dirflg=r')));
            expect(
              url.contains('driving') || url.contains('dirflg=d'),
              isTrue,
              reason: url,
            );
          }
        }
      }
    });
  });

  group('CarMapsUrls.build with a blank address', () {
    test('returns null for empty and whitespace-only addresses', () {
      for (final app in MapsAppPreference.values) {
        for (final blank in ['', ' ', '   ', '\n', ' \t ']) {
          expect(
            CarMapsUrls(osVersion: unified).build(blank, app),
            isNull,
            reason: '"$blank" with ${app.name}',
          );
        }
      }
    });

    test('trims the address before encoding', () {
      final urls = CarMapsUrls(osVersion: unified)
          .build('  1 Main St \n', MapsAppPreference.googleMaps)!;

      expect(
        urls.carUrl,
        'comgooglemaps://?daddr=1%20Main%20St&directionsmode=driving',
      );
      expect(urls.carFallbackUrl, appleDriving('1 Main St', unified));
    });
  });

  group('CarMapsUrls encoding', () {
    test('spaces become %20, never + or a raw space', () {
      final urls = CarMapsUrls(osVersion: unified)
          .build('10 Downing Street London', MapsAppPreference.googleMaps)!;

      expect(urls.carUrl, contains('10%20Downing%20Street%20London'));
      expect(urls.carUrl, isNot(contains(' ')));
      expect(urls.carUrl, isNot(contains('+')));
      expect(urls.carFallbackUrl, contains('10%20Downing%20Street%20London'));
    });

    test('an ampersand cannot start a new query parameter', () {
      final google = CarMapsUrls(osVersion: unified)
          .build('Tom & Jerry St', MapsAppPreference.googleMaps)!;
      final apple = CarMapsUrls(osVersion: unified)
          .build('Tom & Jerry St', MapsAppPreference.appleMaps)!;

      expect(
        google.carUrl,
        'comgooglemaps://?daddr=Tom%20%26%20Jerry%20St&directionsmode=driving',
      );
      expect(google.carUrl, isNot(contains('Tom & ')));
      expect(apple.carUrl, contains('destination=Tom%20%26%20Jerry%20St&'));
    });

    test('non-ASCII characters are percent-encoded as UTF-8', () {
      const addr = 'Café Zürich 東京';
      final google = CarMapsUrls(osVersion: unified)
          .build(addr, MapsAppPreference.googleMaps)!;

      expect(
        google.carUrl,
        'comgooglemaps://?daddr=${Uri.encodeComponent(addr)}'
        '&directionsmode=driving',
      );
      expect(google.carUrl, contains('Caf%C3%A9'));
      expect(google.carUrl, contains('Z%C3%BCrich'));
      expect(google.carUrl, matches(RegExp(r'^[\x21-\x7e]+$')));
      expect(google.carFallbackUrl, contains('Caf%C3%A9'));
    });

    test('reserved characters (#, ?, comma, slash) are encoded', () {
      final urls = CarMapsUrls(osVersion: unified)
          .build('1 Main St, Apt #2?/x', MapsAppPreference.googleMaps)!;

      expect(urls.carUrl, contains('1%20Main%20St%2C%20Apt%20%232%3F%2Fx'));
    });

    test('Apple URL equals the launcher URL for the same address', () {
      const addr = 'Tom & Jerry, Café #2';
      for (final os in [unified, legacy]) {
        expect(
          CarMapsUrls(osVersion: os)
              .build(addr, MapsAppPreference.appleMaps)!
              .carUrl,
          appleDriving(addr, os),
        );
      }
    });
  });

  group('CarMapsUrls.googleCarUrl', () {
    test('builds the driving daddr URL', () {
      expect(
        CarMapsUrls.googleCarUrl('1 Main St'),
        'comgooglemaps://?daddr=1%20Main%20St&directionsmode=driving',
      );
    });

    test('matches the Google carUrl from build', () {
      expect(
        CarMapsUrls.googleCarUrl(address),
        CarMapsUrls().build(address, MapsAppPreference.googleMaps)!.carUrl,
      );
    });
  });
}
