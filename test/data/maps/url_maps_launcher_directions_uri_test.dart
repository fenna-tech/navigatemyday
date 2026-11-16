import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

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

      expect(uri, appleDirectionsUri(address, TravelMode.walking));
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
