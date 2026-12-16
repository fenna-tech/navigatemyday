import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// The Apple unified URL with the auto-start flag off: `start=0` (omitted
/// autoStart means off, B11-R1).
Uri appleUnifiedNoStart(String address, TravelMode mode) => Uri(
  scheme: 'https',
  host: 'maps.apple.com',
  path: '/directions',
  query:
      'destination=${Uri.encodeComponent(address)}'
      '&mode=${mode.name}&start=0',
);

void main() {
  const address = '1 Main St, Apt #2';

  UrlMapsLauncher make(
    TargetPlatform platform, {
    List<Uri>? launched,
    String osVersion = 'Version 18.4 (Build 1)',
  }) => UrlMapsLauncher(
    platform: platform,
    osVersion: osVersion,
    launch: (uri) async {
      launched?.add(uri);
      return true;
    },
  );

  group('UrlMapsLauncher.directionsUri', () {
    test('Apple Maps on iOS 18.4 returns the unified URL', () {
      final uri = make(TargetPlatform.iOS).directionsUri(
        address: address,
        mode: TravelMode.walking,
        app: MapsAppPreference.appleMaps,
      );

      expect(uri, appleUnifiedNoStart(address, TravelMode.walking));
    });

    test('Apple Maps below iOS 18.4 returns the legacy URL', () {
      final uri = make(TargetPlatform.iOS, osVersion: 'Version 17.4 (Build 1)')
          .directionsUri(
            address: address,
            mode: TravelMode.transit,
            app: MapsAppPreference.appleMaps,
          );

      expect(uri, appleLegacyDirectionsUri(address, TravelMode.transit));
    });

    test('Google Maps on iOS returns the Google URL', () {
      final uri = make(TargetPlatform.iOS).directionsUri(
        address: address,
        mode: TravelMode.cycling,
        app: MapsAppPreference.googleMaps,
      );

      expect(uri, googleDirectionsUri(address, TravelMode.cycling));
    });

    test('P-R61: Google Maps gets the place id after the address text', () {
      final uri = make(TargetPlatform.android).directionsUri(
        address: '1150 Dundas St, London, ON N5W 3A7, Canada',
        mode: TravelMode.driving,
        googlePlaceId: 'ChIJ_pizza',
      )!;
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters, {
        'api': '1',
        'destination': '1150 Dundas St, London, ON N5W 3A7, Canada',
        'destination_place_id': 'ChIJ_pizza',
        'travelmode': 'driving',
      });
    });

    test('P-R61: a blank place id is left out of the Google URL', () {
      final uri = make(TargetPlatform.android).directionsUri(
        address: address,
        mode: TravelMode.driving,
        googlePlaceId: '  ',
      );
      expect(uri, googleDirectionsUri(address, TravelMode.driving));
      expect(uri!.query, isNot(contains('place_id')));
    });

    test('P-R61: Apple Maps never gets a Google place id', () {
      for (final os in ['Version 18.4 (Build 1)', 'Version 17.4 (Build 1)']) {
        final uri = make(TargetPlatform.iOS, osVersion: os).directionsUri(
          address: address,
          mode: TravelMode.driving,
          app: MapsAppPreference.appleMaps,
          googlePlaceId: 'ChIJ_pizza',
        );
        expect(uri!.host, 'maps.apple.com');
        expect(uri.query, isNot(contains('ChIJ_pizza')), reason: os);
      }
    });

    test('Android ignores an Apple Maps preference and returns Google', () {
      final uri = make(TargetPlatform.android).directionsUri(
        address: address,
        mode: TravelMode.driving,
        app: MapsAppPreference.appleMaps,
      );

      expect(uri, googleDirectionsUri(address, TravelMode.driving));
    });

    test('no preference follows the platform default', () {
      expect(
        make(TargetPlatform.iOS)
            .directionsUri(address: address, mode: TravelMode.driving)
            ?.host,
        'maps.apple.com',
      );
      expect(
        make(TargetPlatform.android)
            .directionsUri(address: address, mode: TravelMode.driving)
            ?.host,
        'www.google.com',
      );
    });

    test('trims the address', () {
      final uri = make(TargetPlatform.android)
          .directionsUri(address: '  $address \n', mode: TravelMode.driving);

      expect(uri, googleDirectionsUri(address, TravelMode.driving));
    });

    test('blank or whitespace address returns null', () {
      final l = make(TargetPlatform.iOS);
      expect(l.directionsUri(address: '', mode: TravelMode.driving), isNull);
      expect(
        l.directionsUri(address: '  \t\n', mode: TravelMode.driving),
        isNull,
      );
    });

    group('autoStart', () {
      test(
        'S-R48/S-R49 (B11-R1): directionsUri adds the auto-start flag only to the form that '
        'supports it (Google dir_action, Apple unified start=0; legacy and geo '
        'never)',
        () {
          final rows =
              <
                ({
                  String name,
                  TargetPlatform platform,
                  String osVersion,
                  MapsAppPreference? app,
                  String form,
                })
              >[
                (
                  name: 'Google on iOS',
                  platform: TargetPlatform.iOS,
                  osVersion: 'Version 18.4 (Build 1)',
                  app: MapsAppPreference.googleMaps,
                  form: 'google',
                ),
                (
                  name: 'Apple unified on iOS 18.4',
                  platform: TargetPlatform.iOS,
                  osVersion: 'Version 18.4 (Build 1)',
                  app: MapsAppPreference.appleMaps,
                  form: 'unified',
                ),
                (
                  name: 'Apple legacy on iOS 17.4',
                  platform: TargetPlatform.iOS,
                  osVersion: 'Version 17.4 (Build 1)',
                  app: MapsAppPreference.appleMaps,
                  form: 'legacy',
                ),
                (
                  name: 'Google on Android (no preference)',
                  platform: TargetPlatform.android,
                  osVersion: 'Version 18.4 (Build 1)',
                  app: null,
                  form: 'google',
                ),
              ];

          for (final row in rows) {
            final l = make(row.platform, osVersion: row.osVersion);
            Uri? build(bool? autoStart) => autoStart == null
                ? l.directionsUri(
                    address: address,
                    mode: TravelMode.driving,
                    app: row.app,
                  )
                : l.directionsUri(
                    address: address,
                    mode: TravelMode.driving,
                    app: row.app,
                    autoStart: autoStart,
                  );
            final on = build(true)!;
            final off = build(false)!;
            final omitted = build(null)!;
            final reason = row.name;

            expect(omitted, off, reason: reason);
            switch (row.form) {
              case 'google':
                expect(
                  on.queryParameters['dir_action'],
                  'navigate',
                  reason: reason,
                );
                expect(
                  off.queryParameters.containsKey('dir_action'),
                  isFalse,
                  reason: reason,
                );
                expect(
                  off.queryParameters.containsKey('start'),
                  isFalse,
                  reason: reason,
                );
              case 'unified':
                expect(off.queryParameters['start'], '0', reason: reason);
                expect(
                  on.queryParameters.containsKey('start'),
                  isFalse,
                  reason: reason,
                );
                for (final u in [on, off]) {
                  expect(
                    u.queryParameters.containsKey('dir_action'),
                    isFalse,
                    reason: reason,
                  );
                }
              case 'legacy':
                expect(on, off, reason: reason);
                for (final u in [on, off]) {
                  expect(
                    u.queryParameters.containsKey('start'),
                    isFalse,
                    reason: reason,
                  );
                  expect(
                    u.queryParameters.containsKey('dir_action'),
                    isFalse,
                    reason: reason,
                  );
                }
              default:
                fail('unknown form ${row.form}');
            }
          }
        },
      );
    });

    test(
      'equals the first URL openDirections launches, for every case',
      () async {
        for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
          for (final version in [
            'Version 17.4 (Build 1)',
            'Version 18.4 (Build 1)',
          ]) {
            for (final app in [null, ...MapsAppPreference.values]) {
              for (final mode in TravelMode.values) {
                final launched = <Uri>[];
                final l = make(
                  platform,
                  launched: launched,
                  osVersion: version,
                );

                await l.openDirections(address: address, mode: mode, app: app);

                expect(
                  launched.first,
                  l.directionsUri(address: address, mode: mode, app: app),
                  reason: '$platform $version $app $mode',
                );
              }
            }
          }
        }
      },
    );
  });
}
