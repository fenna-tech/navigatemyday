import 'package:freezed_annotation/freezed_annotation.dart';

part 'calendar_choice.freezed.dart';
part 'calendar_choice.g.dart';

/// The user's calendar selection within one provider: a primary calendar and
/// any number of extra calendars. The primary is never also an extra.
///
/// An empty [primaryId] means "nothing chosen yet" (the default outside the
/// demo profile, where no calendars exist).
///
/// `makeCollectionsUnmodifiable: false` because freezed's wrapper emits a
/// `final` constructor parameter that the Dart 3.13 analyzer rejects. Treat
/// [extraIds] as read-only; equality is still by content.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class CalendarChoice with _$CalendarChoice {
  const factory CalendarChoice({
    required String primaryId,
    @Default(<String>{}) Set<String> extraIds,
  }) = _CalendarChoice;

  factory CalendarChoice.fromJson(Map<String, dynamic> json) =>
      _$CalendarChoiceFromJson(json);
}
