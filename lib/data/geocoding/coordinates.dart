/// Parses a location text that is nothing but a coordinate pair.
///
/// Accepts decimal degrees as "lat, lng", "lat,lng" or "lat lng", with an
/// optional `geo:` prefix (also ignoring a `?q=...` query) and an optional
/// `°` after each number. Returns `null` for anything else: other words,
/// a single number, integers only (a house number plus a unit, "12 34"), or
/// values out of range (|lat| > 90, |lng| > 180).
({double lat, double lng})? parseCoordinates(String text) {
  var t = text.trim();
  if (t.toLowerCase().startsWith('geo:')) {
    t = t.substring(4);
    final q = t.indexOf('?');
    if (q >= 0) t = t.substring(0, q);
    t = t.trim();
  }
  final m = _pair.firstMatch(t);
  if (m == null) return null;
  final latText = m.group(1)!;
  final lngText = m.group(2)!;
  // At least one decimal: "12 34" is an address fragment, not a point.
  if (!latText.contains('.') && !lngText.contains('.')) return null;
  final lat = double.tryParse(latText);
  final lng = double.tryParse(lngText);
  if (lat == null || lng == null) return null;
  if (lat.abs() > 90 || lng.abs() > 180) return null;
  return (lat: lat, lng: lng);
}

final _pair = RegExp(
  r'^([+-]?\d{1,3}(?:\.\d+)?)\s*°?\s*(?:,\s*|\s+)([+-]?\d{1,3}(?:\.\d+)?)\s*°?$',
);
