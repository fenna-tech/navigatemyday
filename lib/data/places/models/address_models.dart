import 'package:freezed_annotation/freezed_annotation.dart';

part 'address_models.freezed.dart';

/// One address autocomplete result.
@freezed
abstract class AddressSuggestion with _$AddressSuggestion {
  const factory AddressSuggestion({
    /// Google place id; pass it to `AddressSearch.details`.
    required String placeId,

    /// E.g. `742 Evergreen Ter`.
    required String primaryText,

    /// E.g. `Boston, MA, USA`.
    String? secondaryText,

    /// What fills the address field when chosen (P-R29).
    required String fullText,

    /// Straight-line distance from the user, in metres; null when the search
    /// had no position (P-R59).
    int? distanceMeters,
  }) = _AddressSuggestion;
}

/// The text an event's location gets for a chosen suggestion once Place
/// Details has answered (P-R60): the formatted address, led by the place's
/// name when the suggestion is a business or landmark rather than a street
/// address. `Pizza Pizza, Dundas Street` becomes
/// `Pizza Pizza, 1150 Dundas St, London, ON N5W 3A7, Canada`, which maps apps
/// can find; the suggestion text alone has no street number.
String resolvedLocationText(
  AddressSuggestion suggestion,
  AddressDetails details,
) {
  final formatted = details.formattedAddress.trim();
  final name = suggestion.primaryText.trim();
  if (formatted.isEmpty) return suggestion.fullText.trim();
  if (name.isEmpty || formatted.toLowerCase().startsWith(name.toLowerCase())) {
    return formatted;
  }
  return '$name, $formatted';
}

/// What Place Details returns for a chosen suggestion (P-R32).
@freezed
abstract class AddressDetails with _$AddressDetails {
  const factory AddressDetails({
    required String placeId,
    required String formattedAddress,
    required double lat,
    required double lng,
  }) = _AddressDetails;
}
