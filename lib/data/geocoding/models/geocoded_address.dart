import 'package:freezed_annotation/freezed_annotation.dart';

part 'geocoded_address.freezed.dart';

/// Structured address parts from the phone's geocoder.
///
/// Every part is optional (geocoders return what they know). [province] and
/// [country] / [isoCountryCode] are kept for the out-of-area check (M13-9);
/// they are never spoken in M12.
@freezed
abstract class GeocodedAddress with _$GeocodedAddress {
  const factory GeocodedAddress({
    String? unit,
    String? streetNumber,
    String? street,
    String? city,
    String? province,
    String? postalCode,
    String? country,
    String? isoCountryCode,
  }) = _GeocodedAddress;
}
