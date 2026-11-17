import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../../fixtures/settings_fixtures.dart';

void main() {
  group('AppSettings.initial', () {
    test('S-R2: onboarding has not been completed', () {
      expect(fxFreshSettings().hasOnboarded, isFalse);
    });

    test('S-R31, Q7: iOS defaults to Apple Maps and Apple Calendar', () {
      final s = fxFreshSettings(platform: TargetPlatform.iOS);
      expect(s.mapsApp, MapsAppPreference.appleMaps);
      expect(s.activeSource, CalendarSource.apple);
    });

    test('S-R31, Q7: Android defaults to Google Maps and Google Calendar', () {
      final s = fxFreshSettings(platform: TargetPlatform.android);
      expect(s.mapsApp, MapsAppPreference.googleMaps);
      expect(s.activeSource, CalendarSource.google);
    });

    test('Q15: the 24-hour setting is the value passed in', () {
      expect(fxFreshSettings(use24HourTime: true).use24HourTime, isTrue);
      expect(fxFreshSettings(use24HourTime: false).use24HourTime, isFalse);
    });

    test('keeps the legacy defaults of the settings that stay', () {
      final s = fxFreshSettings();
      expect(s.defaultTravelMode, TravelMode.driving);
      expect(s.leaveByReminders, isTrue);
      expect(s.assistedCareEnabled, isFalse);
      expect(s.simpleDisplay, isTrue);
      expect(s.showLaterToday, isTrue);
      expect(s.assistedGroupId, isNull);
      expect(s.themePreference, AppThemePreference.system);
      expect(s.colorScheme, AppColorScheme.earth);
      expect(s.showPageBar, isFalse);
    });

    test('S-R39: no calendar choices outside demo', () {
      expect(fxFreshSettings().choicesBySource, isEmpty);
    });
  });

  group('activeChoice', () {
    test('S-R40: an empty primary when the active source has no choice', () {
      expect(
        fxFreshSettings().activeChoice,
        const CalendarChoice(primaryId: ''),
      );
    });

    test('is the choice of the active source', () {
      final s = fxFreshSettings().copyWith(
        activeSource: CalendarSource.google,
        choicesBySource: fxDemoChoices(),
      );
      expect(s.activeChoice.primaryId, 'google_primary');
      expect(s.activeChoice.extraIds, {'google_family'});
    });
  });

  group('equality and copyWith', () {
    test('equal by content, including the choices map', () {
      expect(fxCustomSettings(), fxCustomSettings());
      expect(fxCustomSettings().hashCode, fxCustomSettings().hashCode);
    });

    test('a changed field makes them differ', () {
      expect(
        fxCustomSettings().copyWith(showPageBar: false),
        isNot(fxCustomSettings()),
      );
    });

    test('choices with the same extras in another order are equal', () {
      const a = CalendarChoice(primaryId: 'p', extraIds: {'x', 'y'});
      const b = CalendarChoice(primaryId: 'p', extraIds: {'y', 'x'});
      expect(a, b);
    });
  });

  group('CalendarChoice JSON', () {
    test('round-trips', () {
      const choice = CalendarChoice(primaryId: 'p', extraIds: {'x', 'y'});
      expect(CalendarChoice.fromJson(choice.toJson()), choice);
    });

    test('a missing extraIds reads as empty', () {
      expect(
        CalendarChoice.fromJson({'primaryId': 'p'}),
        const CalendarChoice(primaryId: 'p'),
      );
    });

    test('a missing primaryId is rejected', () {
      expect(() => CalendarChoice.fromJson({}), throwsA(anything));
    });
  });

  group('platform helpers', () {
    test('S-R31: Apple Maps is offered on iOS only', () {
      expect(MapsAppPreference.availableOn(TargetPlatform.iOS), [
        MapsAppPreference.appleMaps,
        MapsAppPreference.googleMaps,
      ]);
      expect(MapsAppPreference.availableOn(TargetPlatform.android), [
        MapsAppPreference.googleMaps,
      ]);
    });

    test('S-R31: resolve keeps a possible value and maps the rest', () {
      expect(
        MapsAppPreference.resolve(
          TargetPlatform.iOS,
          MapsAppPreference.googleMaps,
        ),
        MapsAppPreference.googleMaps,
      );
      expect(
        MapsAppPreference.resolve(
          TargetPlatform.android,
          MapsAppPreference.appleMaps,
        ),
        MapsAppPreference.googleMaps,
      );
      expect(
        MapsAppPreference.resolve(TargetPlatform.iOS, null),
        MapsAppPreference.appleMaps,
      );
      expect(
        MapsAppPreference.resolve(TargetPlatform.android, null),
        MapsAppPreference.googleMaps,
      );
    });

    test('Q7: Apple Calendar is available on iOS only', () {
      expect(CalendarSource.apple.isAvailableOn(TargetPlatform.iOS), isTrue);
      expect(
        CalendarSource.apple.isAvailableOn(TargetPlatform.android),
        isFalse,
      );
      expect(
        CalendarSource.google.isAvailableOn(TargetPlatform.android),
        isTrue,
      );
      expect(
        CalendarSource.microsoft.isAvailableOn(TargetPlatform.android),
        isTrue,
      );
    });

    test('tryParse returns null for an unknown or null name', () {
      expect(MapsAppPreference.tryParse('bing'), isNull);
      expect(MapsAppPreference.tryParse(null), isNull);
      expect(CalendarSource.tryParse('yahoo'), isNull);
      expect(AppThemePreference.tryParse('neon'), isNull);
      expect(AppThemePreference.tryParse('dark'), AppThemePreference.dark);
    });
  });
}
