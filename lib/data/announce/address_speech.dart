/// Rewrites a postal address so text-to-speech reads it the way a person would.
///
/// English / US-style only for now; other locales and non-US address formats
/// pass through mostly unchanged. The function is pure and conservative: when a
/// token is ambiguous it is left exactly as written.
///
/// Rules (applied per comma-separated segment; commas are kept as pauses):
///
/// * Whitespace is collapsed. Newlines act like commas. Empty segments are
///   dropped.
/// * Street types, whole tokens, case-insensitive, optional trailing `.`:
///   Ave/Av -> Avenue, Rd -> Road, Blvd -> Boulevard, Ln -> Lane, Ct -> Court,
///   Pl -> Place, Pkwy -> Parkway, Hwy -> Highway, Sq -> Square,
///   Ter -> Terrace, Cir -> Circle, Hts -> Heights. Except Hwy, they need a
///   preceding non-numeric token ("Ct" alone stays). An uppercase `CT` followed
///   by a ZIP code is the state, not Court.
/// * `St`: Street when it ends the segment or is followed by a unit or
///   directional ("Main St", "Main St Apt 4", "Main St N"). Saint when it starts
///   the segment or follows a house number and a capitalized word follows
///   ("St Kilda Rd", "St. Johns Ave", "St Louis"), or when a street type
///   follows later ("Old St Johns Rd"). Otherwise unchanged ("Main St
///   Springfield" is ambiguous).
/// * `Dr`: Drive only when preceded by a non-numeric word and followed by
///   nothing (segment end), a unit or a directional. "Dr Smith Clinic" stays.
/// * `Mt` -> Mount when a capitalized word follows.
/// * Directionals N/S/E/W/NE/NW/SE/SW (with or without `.`), uppercase only:
///   North, South, East, West, Northeast, Northwest, Southeast, Southwest.
///   Converted only as a prefix (segment start or after a house number, not
///   before a ZIP code, so the state `NE` survives) or as a suffix after a
///   street type ("Pennsylvania Ave NW", "Hwy 101 N"). Never right after a unit
///   word ("Apt E").
/// * Units: `#4B` / `# 4B` -> "unit 4 B"; Apt -> Apartment; Ste -> Suite;
///   Fl -> Floor (only before a 1-3 digit number or after a number/ordinal, so
///   the state `FL` survives); `Unit`/`Suite`/`Floor` unchanged. In a unit
///   designator, 1-2 letters after a number are spelled apart ("4B" -> "4 B").
///   Ordinals ("3rd") are never split.
/// * House number (leading number of the first segment, or of the second when
///   the first is only a unit such as "Apt 4"; only when more tokens
///   follow, no leading zero, optional single letter suffix): 1-2 digits
///   unchanged; 3 digits -> "9 05"; 4 digits -> "12 34"; 5+ digits digit by
///   digit. Round numbers ending in 00 ("100", "1200") are left alone because
///   speech says them as "one hundred" / "twelve hundred".
/// * US ZIP codes (5 or 5-4 digits) that end the address, or end the segment
///   before a country ("..., IL 62704, USA"), are read digit by digit.
String speakableAddress(String address) {
  final segments = address
      .split(RegExp(r'[,\n\r]+'))
      .map((s) => s.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList())
      .where((tokens) => tokens.isNotEmpty)
      .toList();
  if (segments.isEmpty) return '';

  final zip = _findZip(segments);
  // A leading unit-only segment ("Apt 4, 905 Main St") does not count as the
  // street line, so the house number is the second segment's first token.
  final streetLine = _isUnitSegment(segments.first) && segments.length > 1
      ? 1
      : 0;
  final spoken = <String>[];
  for (var s = 0; s < segments.length; s++) {
    final words = _speakSegment(
      segments[s],
      isFirstSegment: s == streetLine,
      zipIndex: zip != null && zip.segment == s ? zip.token : -1,
    );
    if (words.isNotEmpty) spoken.add(words.join(' '));
  }
  return spoken.join(', ');
}

const _streetAbbreviations = <String, String>{
  'ave': 'Avenue',
  'av': 'Avenue',
  'rd': 'Road',
  'blvd': 'Boulevard',
  'ln': 'Lane',
  'ct': 'Court',
  'pl': 'Place',
  'pkwy': 'Parkway',
  'sq': 'Square',
  'ter': 'Terrace',
  'cir': 'Circle',
  'hts': 'Heights',
};

const _streetTypeWords = <String>{
  'st', 'street', 'ave', 'av', 'avenue', 'rd', 'road', 'dr', 'drive', //
  'blvd', 'boulevard', 'ln', 'lane', 'ct', 'court', 'pl', 'place',
  'pkwy', 'parkway', 'hwy', 'highway', 'sq', 'square', 'ter', 'terrace',
  'cir', 'circle', 'hts', 'heights', 'way',
};

const _directionals = <String, String>{
  'N': 'North',
  'S': 'South',
  'E': 'East',
  'W': 'West',
  'NE': 'Northeast',
  'NW': 'Northwest',
  'SE': 'Southeast',
  'SW': 'Southwest',
};

const _unitWords = <String>{
  'apt', 'apartment', 'ste', 'suite', 'unit', 'fl', 'floor', 'bldg', //
  'building', 'rm', 'room',
};

const _highwayWords = <String>{'hwy', 'highway', 'route', 'rte', 'rt'};

final _zipRe = RegExp(r'^\d{5}(-\d{4})?$');
final _houseNumberRe = RegExp(r'^([1-9]\d*)([A-Za-z]?)$');
final _digitsRe = RegExp(r'^\d+$');
final _ordinalRe = RegExp(r'^\d+(st|nd|rd|th)$', caseSensitive: false);
final _upperStartRe = RegExp(r'^[A-Z]');

/// A short segment that is only a unit designator ("Apt 4B", "#12", "Unit 3").
bool _isUnitSegment(List<String> tokens) =>
    tokens.length <= 3 &&
    _isUnitWord(tokens.first) &&
    !_isStreetType(tokens.first);

String _core(String t) => t.endsWith('.') ? t.substring(0, t.length - 1) : t;

String _lc(String t) => _core(t).toLowerCase();

bool _isNumber(String t) => _digitsRe.hasMatch(t);

bool _isZip(String t) => _zipRe.hasMatch(t);

bool _isDirectional(String t) => _directionals.containsKey(_core(t));

bool _isUnitWord(String t) => t.startsWith('#') || _unitWords.contains(_lc(t));

bool _isStreetType(String t) => _streetTypeWords.contains(_lc(t));

bool _isCapitalized(String t) => _upperStartRe.hasMatch(t);

String _digitByDigit(String digits) => digits.split('').join(' ');

/// "4B" -> "4 B" (1-2 letters after a number, ordinals untouched).
String _designator(String token) {
  final m = RegExp(r'^(\d+)([A-Za-z]{1,2})$').firstMatch(token);
  if (m == null) return token;
  final letters = m.group(2)!;
  if (const {'st', 'nd', 'rd', 'th'}.contains(letters.toLowerCase())) {
    return token;
  }
  return '${m.group(1)} ${letters.split('').join(' ')}';
}

String _houseNumber(String token) {
  final m = _houseNumberRe.firstMatch(token);
  if (m == null) return token;
  final d = m.group(1)!;
  final letter = m.group(2)!;
  String spoken;
  if (d.length <= 2 || (d.length <= 4 && d.endsWith('00'))) {
    spoken = d;
  } else if (d.length == 3) {
    spoken = '${d[0]} ${d.substring(1)}';
  } else if (d.length == 4) {
    spoken = '${d.substring(0, 2)} ${d.substring(2)}';
  } else {
    spoken = _digitByDigit(d);
  }
  return letter.isEmpty ? spoken : '$spoken $letter';
}

class _ZipPosition {
  const _ZipPosition(this.segment, this.token);
  final int segment;
  final int token;
}

/// Number of leading tokens of [tokens] excluding a trailing country name.
int _withoutCountry(List<String> tokens) {
  final joined = tokens.map((t) => t.toLowerCase()).toList();
  const countries = <List<String>>[
    ['united', 'states', 'of', 'america'],
    ['united', 'states'],
    ['usa'],
    ['u.s.a.'],
    ['u.s.a'],
    ['u.s.'],
    ['us'],
  ];
  for (final c in countries) {
    if (joined.length >= c.length) {
      final tail = joined.sublist(joined.length - c.length);
      var same = true;
      for (var i = 0; i < c.length; i++) {
        if (tail[i] != c[i]) same = false;
      }
      if (same) return joined.length - c.length;
    }
  }
  return tokens.length;
}

_ZipPosition? _findZip(List<List<String>> segments) {
  final last = segments.length - 1;
  final lastTokens = segments[last];
  final end = _withoutCountry(lastTokens);
  if (end > 0 && _isZip(lastTokens[end - 1])) {
    final idx = end - 1;
    if (!(last == 0 && idx == 0)) return _ZipPosition(last, idx);
  }
  // ZIP ends the segment before a country-only last segment.
  if (last >= 1 &&
      lastTokens.every((t) => RegExp(r'^[A-Za-z.]+$').hasMatch(t))) {
    final seg = segments[last - 1];
    if (seg.length >= 2 && _isZip(seg.last)) {
      return _ZipPosition(last - 1, seg.length - 1);
    }
  }
  return null;
}

List<String> _speakSegment(
  List<String> tokens, {
  required bool isFirstSegment,
  required int zipIndex,
}) {
  final out = <String>[];
  for (var i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    final c = _core(t);
    final lc = c.toLowerCase();
    final prev = i > 0 ? tokens[i - 1] : null;
    final next = i + 1 < tokens.length ? tokens[i + 1] : null;
    final prevIsNumeric = prev != null && _isNumber(prev);
    final prevIsHeadWord = prev != null && !prevIsNumeric;
    final inUnit =
        prev != null && (prev == '#' || _unitWords.contains(_lc(prev)));

    // Units.
    if (t == '#') {
      if (next == null) {
        out.add(t);
      } else if (!(prev != null && _unitWords.contains(_lc(prev)))) {
        out.add('unit');
      }
      continue;
    }
    if (t.startsWith('#')) {
      final designator = _designator(t.substring(1));
      final afterUnitWord = prev != null && _unitWords.contains(_lc(prev));
      out.add(afterUnitWord ? designator : 'unit $designator');
      continue;
    }
    // ZIP code (before unit designators: "FL 32801").
    if (i == zipIndex) {
      out.add(_digitByDigit(t.replaceAll('-', '')));
      continue;
    }

    if (inUnit) {
      out.add(_designator(t));
      continue;
    }
    if (lc == 'apt') {
      out.add('Apartment');
      continue;
    }
    if (lc == 'ste') {
      out.add('Suite');
      continue;
    }
    if (lc == 'fl') {
      final floorNumber = next != null && RegExp(r'^\d{1,3}$').hasMatch(next);
      final afterNumber =
          prev != null && (_isNumber(prev) || _ordinalRe.hasMatch(prev));
      out.add(floorNumber || afterNumber ? 'Floor' : t);
      continue;
    }

    // House number.
    if (isFirstSegment &&
        i == 0 &&
        next != null &&
        _houseNumberRe.hasMatch(t)) {
      out.add(_houseNumber(t));
      continue;
    }

    // Directionals (uppercase only).
    if (_isDirectional(t)) {
      final prefix =
          next != null &&
          (prev == null || prevIsNumeric) &&
          !_isZip(next) &&
          !_isDirectional(next);
      final suffix =
          prev != null &&
          (_isStreetType(prev) ||
              (prevIsNumeric &&
                  i >= 2 &&
                  _highwayWords.contains(_lc(tokens[i - 2]))));
      out.add(prefix || suffix ? _directionals[c]! : t);
      continue;
    }

    // St / Dr / Mt need context.
    if (lc == 'st') {
      out.add(_street(tokens, i) ?? t);
      continue;
    }
    if (lc == 'dr') {
      final isDrive =
          prevIsHeadWord &&
          (next == null || _isUnitWord(next) || _isDirectional(next));
      out.add(isDrive ? 'Drive' : t);
      continue;
    }
    if (lc == 'mt') {
      final isMount =
          next != null &&
          _isCapitalized(next) &&
          !const {'us', 'usa'}.contains(_lc(next));
      out.add(isMount ? 'Mount' : t);
      continue;
    }
    if (lc == 'hwy') {
      out.add('Highway');
      continue;
    }

    // Plain street-type abbreviations.
    final full = _streetAbbreviations[lc];
    if (full != null && prevIsHeadWord) {
      final stateCode = c == 'CT' && next != null && _isZip(next);
      out.add(stateCode ? t : full);
      continue;
    }

    out.add(t);
  }
  return out;
}

/// "Street" / "Saint" for the token at [i], or null when ambiguous.
String? _street(List<String> tokens, int i) {
  final prev = i > 0 ? tokens[i - 1] : null;
  final next = i + 1 < tokens.length ? tokens[i + 1] : null;
  final prevIsHeadWord = prev != null && !_isNumber(prev);
  final asStreet = prevIsHeadWord ? 'Street' : null;

  if (next == null) return asStreet;
  if (_isDirectional(next) || _isUnitWord(next)) return asStreet;
  if (_isCapitalized(next)) {
    if (prev == null || _isNumber(prev)) return 'Saint';
    for (var j = i + 2; j < tokens.length; j++) {
      if (_isStreetType(tokens[j])) return 'Saint';
    }
    return null;
  }
  return asStreet;
}
