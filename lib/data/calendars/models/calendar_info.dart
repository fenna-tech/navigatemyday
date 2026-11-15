import 'package:freezed_annotation/freezed_annotation.dart';

part 'calendar_info.freezed.dart';

/// Metadata describing a single calendar of a connected provider.
///
/// Comes from a `CalendarCatalog` (a fake in the demo profile); never
/// persisted.
@freezed
abstract class CalendarInfo with _$CalendarInfo {
  const factory CalendarInfo({
    /// Provider calendar id; stable across launches.
    required String id,
    required String name,

    /// The account the calendar belongs to (e-mail or a provider label).
    required String accountLabel,

    /// ARGB color from the provider (data, not a theme token).
    required int colorValue,

    /// False for subscribed or holiday calendars.
    @Default(true) bool isWritable,
  }) = _CalendarInfo;
}
