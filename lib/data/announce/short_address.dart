import 'package:navigatemyday/data/geocoding/models/geocoded_address.dart';

/// "{unit}, {streetNumber} {street}, {city}" from geocoder parts, skipping
/// missing ones. Province/state, postal code and country are never included.
///
/// With [streetLevel] the unit and house number are dropped ("Robson Street,
/// Vancouver"): used for reverse-geocoded coordinates, where the number is a
/// guess.
///
/// The unit is its own leading segment ("Apt 4, 123 Main St, Springfield") so
/// `speakableAddress` still reads the house number. Returns an empty string
/// when there is neither a street nor a city.
String shortAddressFromGeocoded(GeocodedAddress a, {bool streetLevel = false}) {
  final unit = streetLevel ? null : _t(a.unit);
  final number = streetLevel ? null : _t(a.streetNumber);
  final street = _t(a.street);
  final city = _t(a.city);
  if (street == null && city == null) return '';
  final streetLine = [?number, ?street].join(' ');
  return [
    if (unit != null && streetLine.isNotEmpty) unit,
    if (streetLine.isNotEmpty) streetLine,
    ?city,
  ].join(', ');
}

String? _t(String? s) {
  final t = s?.trim();
  return t == null || t.isEmpty ? null : t;
}

/// Drops trailing postal code, state/province and country from a free-form
/// address ("123 Main St, Springfield, IL 62704, USA" becomes
/// "123 Main St, Springfield").
///
/// Pure and conservative. Peeled from the end only: a US ZIP (`12345`,
/// `12345-6789`), a Canadian postal code, a US state or Canadian
/// province/territory (uppercase abbreviation or full name), and a country
/// (USA, US, United States (of America), Canada, UK, United Kingdom). A state
/// token is dropped only when it is a whole comma segment, follows a postal
/// code, or ends a segment after a plain word (not a number, street type, unit
/// or directional). A full state name that is the only thing after the street
/// line is kept, because it is more likely the city ("123 Main St, New
/// York"). Returns the trimmed input unchanged if nothing would be left.
String stripRegionSuffix(String text) {
  final original = text.trim();
  final segments = original
      .split(RegExp(r'[,\n\r]+'))
      .map((s) => s.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList())
      .where((tokens) => tokens.isNotEmpty)
      .toList();
  if (segments.isEmpty) return original;

  while (segments.isNotEmpty) {
    final tokens = segments.last;
    final hasEarlier = segments.length > 1;
    // "123 Main St, New York": the full name is probably the city.
    final keepFullName =
        segments.length == 2 && RegExp(r'^\d').hasMatch(segments.first.first);
    final removed = _peel(
      tokens,
      hasEarlier: hasEarlier,
      keepFullName: keepFullName,
    );
    if (!removed) break;
    if (tokens.isEmpty) {
      segments.removeLast();
      continue;
    }
    break;
  }
  if (segments.isEmpty) return original;
  return segments.map((s) => s.join(' ')).join(', ');
}

/// Removes region tokens from the tail of [tokens] in place (country, then
/// postal code, then state; never past the state). Returns whether anything
/// was removed. A segment may be emptied only when [hasEarlier].
bool _peel(
  List<String> tokens, {
  required bool hasEarlier,
  required bool keepFullName,
}) {
  var removed = false;
  var peeledPostal = false;

  while (tokens.isNotEmpty) {
    bool whole(int n) => n == tokens.length;

    // Country (multi-token, longest first).
    final country = _matchTail(tokens, _countries);
    if (country > 0 && (hasEarlier || !whole(country))) {
      tokens.removeRange(tokens.length - country, tokens.length);
      removed = true;
      continue;
    }
    if (tokens.last == 'US' && (hasEarlier || tokens.length > 1)) {
      tokens.removeLast();
      removed = true;
      continue;
    }
    // Postal codes.
    final postal = _postalTail(tokens);
    if (postal > 0 && (hasEarlier || !whole(postal))) {
      tokens.removeRange(tokens.length - postal, tokens.length);
      removed = true;
      peeledPostal = true;
      continue;
    }
    // State / province: last step.
    final contextOk = _stateContextOk(tokens, peeledPostal);
    if (_regionAbbreviations.contains(tokens.last) &&
        ((whole(1) && hasEarlier) || (!whole(1) && contextOk))) {
      tokens.removeLast();
      removed = true;
      break;
    }
    final full = _matchTail(tokens, _regionNames);
    if (full > 0) {
      final ok = whole(full) ? hasEarlier && !keepFullName : contextOk;
      if (ok) {
        tokens.removeRange(tokens.length - full, tokens.length);
        removed = true;
      }
    }
    break;
  }
  return removed;
}

/// True when the token before the tail is a plain word, so a trailing
/// state-like token is a state and not part of a street name.
bool _stateContextOk(List<String> tokens, bool peeledPostal) {
  if (tokens.length < 2) return false;
  final prev = tokens[tokens.length - 2];
  if (peeledPostal) return !RegExp(r'^\d+$').hasMatch(prev);
  if (RegExp(r'\d').hasMatch(prev) || prev.startsWith('#')) return false;
  final p = prev.replaceAll('.', '').toLowerCase();
  if (_nonPlainWords.contains(p)) return false;
  return RegExp(r'^[A-Za-zÀ-ɏ\x27-]+$').hasMatch(prev);
}

const _nonPlainWords = <String>{
  'st', 'street', 'ave', 'av', 'avenue', 'rd', 'road', 'dr', 'drive', //
  'blvd', 'boulevard', 'ln', 'lane', 'ct', 'court', 'pl', 'place',
  'pkwy', 'parkway', 'hwy', 'highway', 'sq', 'square', 'ter', 'terrace',
  'cir', 'circle', 'hts', 'heights', 'way', 'apt', 'apartment', 'ste',
  'suite', 'unit', 'fl', 'floor', 'bldg', 'building', 'rm', 'room',
  'n', 's', 'e', 'w', 'ne', 'nw', 'se', 'sw',
};

/// Number of tail tokens forming a postal code (0 when none).
int _postalTail(List<String> tokens) {
  final last = tokens.last;
  if (RegExp(r'^\d{5}(-\d{4})?$').hasMatch(last)) return 1;
  if (RegExp(r'^[A-Za-z]\d[A-Za-z]\d[A-Za-z]\d$').hasMatch(last)) return 1;
  if (tokens.length >= 2 &&
      RegExp(r'^\d[A-Za-z]\d$').hasMatch(last) &&
      RegExp(r'^[A-Za-z]\d[A-Za-z]$').hasMatch(tokens[tokens.length - 2])) {
    return 2;
  }
  return 0;
}

/// Length of the longest entry of [names] matching the tail of [tokens]
/// (tokens compared with trailing dots removed), or 0.
int _matchTail(List<String> tokens, List<List<String>> names) {
  for (final name in names) {
    if (tokens.length < name.length) continue;
    var same = true;
    for (var i = 0; i < name.length; i++) {
      final t = tokens[tokens.length - name.length + i].replaceAll('.', '');
      final n = name[i];
      if (t.toLowerCase() != n.toLowerCase()) {
        same = false;
        break;
      }
    }
    if (same) return name.length;
  }
  return 0;
}

List<List<String>> _split(List<String> names) {
  final lists = names.map((n) => n.split(' ')).toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  return lists;
}

final _countries = _split(const [
  'United States of America',
  'United States',
  'USA',
  'U.S.A',
  'Canada',
  'United Kingdom',
  'UK',
]);

const _regionAbbreviations = <String>{
  // US states, DC and territories.
  'AL', 'AK', 'AZ', 'AR', 'CA', 'CO', 'CT', 'DE', 'FL', 'GA', 'HI', 'ID', //
  'IL', 'IN', 'IA', 'KS', 'KY', 'LA', 'ME', 'MD', 'MA', 'MI', 'MN', 'MS',
  'MO', 'MT', 'NE', 'NV', 'NH', 'NJ', 'NM', 'NY', 'NC', 'ND', 'OH', 'OK',
  'OR', 'PA', 'RI', 'SC', 'SD', 'TN', 'TX', 'UT', 'VT', 'VA', 'WA', 'WV',
  'WI', 'WY', 'DC', 'PR', 'GU', 'VI', 'AS', 'MP',
  // Canadian provinces and territories.
  'AB', 'BC', 'MB', 'NB', 'NL', 'NS', 'NT', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT',
};

final _regionNames = _split(const [
  'Alabama', 'Alaska', 'Arizona', 'Arkansas', 'California', 'Colorado', //
  'Connecticut', 'Delaware', 'Florida', 'Georgia', 'Hawaii', 'Idaho',
  'Illinois', 'Indiana', 'Iowa', 'Kansas', 'Kentucky', 'Louisiana', 'Maine',
  'Maryland', 'Massachusetts', 'Michigan', 'Minnesota', 'Mississippi',
  'Missouri', 'Montana', 'Nebraska', 'Nevada', 'New Hampshire', 'New Jersey',
  'New Mexico', 'New York', 'North Carolina', 'North Dakota', 'Ohio',
  'Oklahoma', 'Oregon', 'Pennsylvania', 'Rhode Island', 'South Carolina',
  'South Dakota', 'Tennessee', 'Texas', 'Utah', 'Vermont', 'Virginia',
  'Washington', 'West Virginia', 'Wisconsin', 'Wyoming',
  'District of Columbia', 'Puerto Rico',
  'Alberta', 'British Columbia', 'Manitoba', 'New Brunswick',
  'Newfoundland and Labrador', 'Nova Scotia', 'Northwest Territories',
  'Nunavut', 'Ontario', 'Prince Edward Island', 'Quebec', 'Québec',
  'Saskatchewan', 'Yukon',
]);

/// A unit designator found in free-form address [text], as written
/// ("Apt 4B", "Unit 12", "Suite 200", "#4"), or the Canadian "205-1234 Main
/// St" prefix as "#205". `null` when there is none.
///
/// The designator must contain a digit or be a single letter ("Apt E"), and
/// may not start with `-`, so "Suite Hotel", "Ste-Anne" and "Unit Park" are not
/// units.
///
/// The phone geocoder does not return units, so the announcement keeps the
/// one from the text.
String? extractUnit(String text) {
  final t = text.trim();
  final word = RegExp(
    r'(?:^|[\s,])((?:apt|apartment|unit|suite|ste)\.?\s*#?\s*(?!-)'
    r'(?:[A-Za-z0-9-]*\d[A-Za-z0-9-]*|[A-Za-z]))(?=$|[\s,])',
    caseSensitive: false,
  ).firstMatch(t);
  if (word != null) return word.group(1)!.replaceAll(RegExp(r'\s+'), ' ');
  final hash = RegExp(r'(?:^|[\s,])(#\s*[A-Za-z0-9-]{1,6})(?=$|[\s,])')
      .firstMatch(t);
  if (hash != null) return hash.group(1)!.replaceAll(RegExp(r'\s+'), '');
  final dash = RegExp(r'^(\d{1,3}[A-Za-z]?)\s*-\s*\d{3,}\s+\S').firstMatch(t);
  if (dash != null) return '#${dash.group(1)}';
  return null;
}
