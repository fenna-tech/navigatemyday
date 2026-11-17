import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// Longest place name; the server's shared-place limit, so any private place
/// can later be moved to a group (P-R19).
const int kMaxPlaceNameLength = 120;

/// Longest address (P-R20).
const int kMaxPlaceAddressLength = 400;

/// `serverCode` of the [BadRequestFailure] for each rejected field, so the UI
/// can show the error under the right field.
const String kPlaceNameInvalid = 'place_name_invalid';
const String kPlaceAddressInvalid = 'place_address_invalid';
const String kPlaceCoordinatesInvalid = 'place_coordinates_invalid';
const String kPlaceIdInvalid = 'place_id_invalid';
const String kPlaceIconInvalid = 'place_icon_invalid';

/// Text and coordinates of a place after trimming and validation.
typedef ValidPlaceFields = ({
  String name,
  String address,
  double? lat,
  double? lng,
  String? googlePlaceId,
  String? siriPhrase,
});

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

AppFailure _bad(String code, String message) =>
    AppFailure.badRequest(serverCode: code, debugMessage: message);

/// Trims and validates the editable fields of a place. Shared by the drift
/// repository and the fake, so both reject the same input.
Result<ValidPlaceFields, AppFailure> validatePlaceFields({
  required String name,
  required String address,
  double? lat,
  double? lng,
  String? googlePlaceId,
  String? siriPhrase,
}) {
  final trimmedName = name.trim();
  if (trimmedName.isEmpty || trimmedName.length > kMaxPlaceNameLength) {
    return Err(
      _bad(kPlaceNameInvalid, 'name must be 1-$kMaxPlaceNameLength characters'),
    );
  }
  final trimmedAddress = address.trim();
  if (trimmedAddress.isEmpty ||
      trimmedAddress.length > kMaxPlaceAddressLength) {
    return Err(
      _bad(
        kPlaceAddressInvalid,
        'address must be 1-$kMaxPlaceAddressLength characters',
      ),
    );
  }
  final coordinates = validateCoordinates(lat: lat, lng: lng);
  if (coordinates case Err(:final error)) return Err(error);
  return Ok((
    name: trimmedName,
    address: trimmedAddress,
    lat: lat,
    lng: lng,
    googlePlaceId: _blankToNull(googlePlaceId),
    siriPhrase: _blankToNull(siriPhrase),
  ));
}

/// The id to store: [requested] trimmed, or `null` result meaning "generate".
/// A blank (but given) id is rejected.
Result<String?, AppFailure> validateRequestedId(String? requested) {
  if (requested == null) return const Ok(null);
  final trimmed = requested.trim();
  if (trimmed.isEmpty) {
    return Err(_bad(kPlaceIdInvalid, 'id must not be blank'));
  }
  return Ok(trimmed);
}

/// [icon] when it is null (the default map pin) or one of
/// `AppIcons.placeIconKeys` (V-PL-12, V-PL-21); otherwise a
/// [AppFailure.badRequest] with [kPlaceIconInvalid]. The key is not trimmed:
/// the picker only produces exact keys.
Result<String?, AppFailure> validatePlaceIcon(String? icon) {
  if (icon == null || AppIcons.placeIconKeys.contains(icon)) return Ok(icon);
  return Err(_bad(kPlaceIconInvalid, 'icon is not one of the place icons'));
}

/// Both coordinates set (finite, in range) or both null.
Result<void, AppFailure> validateCoordinates({double? lat, double? lng}) {
  if ((lat == null) != (lng == null)) {
    return Err(_bad(kPlaceCoordinatesInvalid, 'lat and lng go together'));
  }
  if (lat != null && lng != null) {
    final inRange =
        lat.isFinite &&
        lng.isFinite &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
    if (!inRange) {
      return Err(_bad(kPlaceCoordinatesInvalid, 'lat/lng out of range'));
    }
  }
  return const Ok<void, AppFailure>(null);
}

/// `coordinatesFetchedAt` of a new place: [now] when the coordinates come with
/// a Google place id (they are Google's, so the 30-day policy applies), else
/// null (typed text, or coordinates of unknown origin: no expiry).
DateTime? fetchedAtForNew(ValidPlaceFields fields, DateTime now) =>
    fields.lat != null && fields.googlePlaceId != null ? now : null;

/// `coordinatesFetchedAt` after an edit: null without coordinates; [now] when
/// Google coordinates were just chosen (the coordinates or the place id
/// changed); otherwise what is stored.
DateTime? fetchedAtForUpdate({
  required SavedPlace existing,
  required ValidPlaceFields fields,
  required DateTime now,
}) {
  if (fields.lat == null || fields.lng == null) return null;
  if (fields.googlePlaceId == null) return existing.coordinatesFetchedAt;
  final changed =
      fields.lat != existing.lat ||
      fields.lng != existing.lng ||
      fields.googlePlaceId != existing.googlePlaceId;
  return changed ? now : existing.coordinatesFetchedAt;
}
