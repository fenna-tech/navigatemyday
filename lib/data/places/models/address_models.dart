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
  }) = _AddressSuggestion;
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
