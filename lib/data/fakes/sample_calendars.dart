import 'package:navigatemyday/data/calendars/models/calendar_choice.dart';
import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';

/// The sample calendars of the demo profile and tests: three per provider,
/// with fake accounts (Settings S-R39). Moved from the legacy settings
/// controller, which seeded them in every build.
const Map<CalendarSource, List<CalendarInfo>> sampleCalendarsBySource = {
  CalendarSource.apple: [
    CalendarInfo(
      id: 'apple_work',
      name: 'Work',
      accountLabel: 'iCloud',
      colorValue: 0xFF2563EB,
    ),
    CalendarInfo(
      id: 'apple_personal',
      name: 'Personal',
      accountLabel: 'iCloud',
      colorValue: 0xFF10B981,
    ),
    CalendarInfo(
      id: 'apple_holidays',
      name: 'US Holidays',
      accountLabel: 'Subscribed',
      colorValue: 0xFFF59E0B,
      isWritable: false,
    ),
  ],
  CalendarSource.google: [
    CalendarInfo(
      id: 'google_primary',
      name: 'Primary',
      accountLabel: 'alex@fenna.tech',
      colorValue: 0xFF2563EB,
    ),
    CalendarInfo(
      id: 'google_family',
      name: 'Family',
      accountLabel: 'alex@fenna.tech',
      colorValue: 0xFF8B5CF6,
    ),
    CalendarInfo(
      id: 'google_holidays',
      name: 'Holidays in United States',
      accountLabel: 'Holidays',
      colorValue: 0xFFEC4899,
      isWritable: false,
    ),
  ],
  CalendarSource.microsoft: [
    CalendarInfo(
      id: 'ms_calendar',
      name: 'Calendar',
      accountLabel: 'alex@outlook.com',
      colorValue: 0xFF0078D4,
    ),
    CalendarInfo(
      id: 'ms_projects',
      name: 'Projects',
      accountLabel: 'alex@outlook.com',
      colorValue: 0xFF059669,
    ),
    CalendarInfo(
      id: 'ms_holidays',
      name: 'United States Holidays',
      accountLabel: 'Subscribed',
      colorValue: 0xFFD97706,
      isWritable: false,
    ),
  ],
};

/// The demo's default selections: a primary and one extra per source. The
/// read-only holiday calendars are not extras, so the demo's holidays stay
/// hidden from Events (S-R40, Events D1).
const Map<CalendarSource, CalendarChoice> sampleChoicesBySource = {
  CalendarSource.apple: CalendarChoice(
    primaryId: 'apple_personal',
    extraIds: {'apple_work'},
  ),
  CalendarSource.google: CalendarChoice(
    primaryId: 'google_primary',
    extraIds: {'google_family'},
  ),
  CalendarSource.microsoft: CalendarChoice(
    primaryId: 'ms_calendar',
    extraIds: {'ms_projects'},
  ),
};
