import 'package:flutter_timezone/flutter_timezone.dart';

/// The device's IANA time zone (for example `Europe/Berlin`), or null when the
/// platform does not say. The Microsoft provider writes all-day events in it;
/// without it, it falls back to `UTC`.
Future<String?> deviceTimeZoneName() async {
  try {
    final zone = await FlutterTimezone.getLocalTimezone();
    final name = zone.identifier.trim();
    return name.isEmpty ? null : name;
  } on Object {
    return null;
  }
}
