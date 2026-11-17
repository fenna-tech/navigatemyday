import 'package:intl/intl.dart';

/// Header date of Home (V-HOME-2): weekday, abbreviated month and day, e.g.
/// `Monday, Nov 16`, in the device's local time and [locale].
String homeHeaderDate(DateTime now, String locale) =>
    DateFormat('EEEE, MMM d', locale).format(now.toLocal());

/// Spoken form of [homeHeaderDate] with the full month name, e.g.
/// `Monday, November 16` (A11Y-HOME-2).
String homeHeaderDateSpoken(DateTime now, String locale) =>
    DateFormat('EEEE, MMMM d', locale).format(now.toLocal());
