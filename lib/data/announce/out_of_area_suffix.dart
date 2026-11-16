import 'package:navigatemyday/data/geocoding/models/geocoded_address.dart';

/// The text to append to a spoken destination address when the destination is
/// in another province/state or country than the user, else ''.
///
/// * Same country, different province/state: ", {city}, {province}".
/// * Different country: ", {city}, {province}, {country}".
/// * Same area, or either side unknown: ''.
///
/// The city is left out when [spoken] (the address text so far) already ends
/// with it. Countries compare by ISO code when both have one, else by name;
/// provinces by name, case-insensitive. Pure.
String outOfAreaSuffix(
  GeocodedAddress? destination,
  GeocodedAddress? user,
  String spoken,
) {
  if (destination == null || user == null) return '';

  final destCountry = _clean(destination.country);
  final differentCountry = _differentCountry(destination, user);
  final destProvince = _clean(destination.province);
  final differentProvince =
      !differentCountry &&
      destProvince.isNotEmpty &&
      _clean(user.province).isNotEmpty &&
      destProvince.toLowerCase() != _clean(user.province).toLowerCase();
  if (!differentCountry && !differentProvince) return '';

  final city = _clean(destination.city);
  final parts = <String>[
    if (city.isNotEmpty && !_endsWith(spoken, city)) city,
    if (destProvince.isNotEmpty) destProvince,
    if (differentCountry && destCountry.isNotEmpty) destCountry,
  ];
  return parts.isEmpty ? '' : ', ${parts.join(', ')}';
}

bool _differentCountry(GeocodedAddress a, GeocodedAddress b) {
  final isoA = _clean(a.isoCountryCode).toLowerCase();
  final isoB = _clean(b.isoCountryCode).toLowerCase();
  if (isoA.isNotEmpty && isoB.isNotEmpty) return isoA != isoB;
  final nameA = _clean(a.country).toLowerCase();
  final nameB = _clean(b.country).toLowerCase();
  if (nameA.isNotEmpty && nameB.isNotEmpty) return nameA != nameB;
  return false;
}

bool _endsWith(String text, String part) {
  final t = text.trim().toLowerCase();
  final p = part.toLowerCase();
  if (!t.endsWith(p)) return false;
  final before = t.length - p.length;
  return before == 0 || !RegExp(r'[a-z0-9À-ɏ]').hasMatch(t[before - 1]);
}

String _clean(String? s) => s?.trim() ?? '';
