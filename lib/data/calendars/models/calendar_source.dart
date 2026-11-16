import 'package:flutter/foundation.dart' show TargetPlatform;

/// Calendar provider integrations. Stored by [name]. Labels are localized in
/// the UI layer.
enum CalendarSource {
  apple,
  google,
  microsoft;

  /// Apple Calendar (EventKit) exists on iOS only; the other two work
  /// everywhere (Settings Q7).
  bool isAvailableOn(TargetPlatform platform) =>
      this != apple || platform == TargetPlatform.iOS;

  /// The source selected on a fresh install: Apple on iOS, Google elsewhere.
  static CalendarSource platformDefault(TargetPlatform platform) =>
      platform == TargetPlatform.iOS ? apple : google;

  /// The value stored as [name], or `null` for an unknown name.
  static CalendarSource? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
