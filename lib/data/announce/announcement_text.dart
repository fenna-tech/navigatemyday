import 'package:navigatemyday/data/announce/address_speech.dart';
import 'package:navigatemyday/data/announce/out_of_area_suffix.dart';
import 'package:navigatemyday/data/announce/short_address.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/geocoding/coordinates.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

/// What the user is heading to, as far as the spoken sentence is concerned.
sealed class AnnounceTarget {
  const AnnounceTarget();
}

/// A saved place (Places, Assisted Care places): announced by [name] only,
/// whether or not the place has an address or coordinates.
final class PlaceAnnounceTarget extends AnnounceTarget {
  const PlaceAnnounceTarget(this.name);
  final String name;
}

/// An event or stop: announced by [title] and a short spoken form of
/// [location] (a free-form address, or raw coordinates).
final class EventAnnounceTarget extends AnnounceTarget {
  const EventAnnounceTarget(this.title, this.location);
  final String title;
  final String location;
}

/// Longest time spent on geocoding before falling back to text rules.
const announceGeocodeBudget = Duration(seconds: 3);

/// The sentence spoken (and shown by Siri/CarPlay) before maps opens.
///
/// * [PlaceAnnounceTarget]: "Heading to {name}." No geocoding.
/// * [EventAnnounceTarget] whose location is raw coordinates: the phone's
///   reverse geocoder gives the area: "Heading to {title}. In the area of:
///   {area}." ("Heading to {title}." when nothing is found). The area is
///   street and city only ("Robson Street, Vancouver"): a reverse-geocoded
///   house number is a guess, so it is dropped.
/// * Other events: "Heading to {title}, at {short address}." (or "Heading to
///   {short address}." when the title is empty or equals the location). The
///   short address is "unit, number street, city" from the forward geocoder
///   when it agrees with the text, else the text with postal code,
///   state/province and country stripped by rules.
///
/// When [userArea] (the user's current province/state and country) is given
/// and the geocoded destination is in another province/state or country, the
/// address gets `outOfAreaSuffix` (", Seattle, Washington" / ", Vancouver,
/// British Columbia, Canada"). Unknown areas and text-only addresses the
/// geocoder could not confirm get no suffix.
///
/// The address always goes through `speakableAddress` exactly once. Returns an
/// empty string when there is nothing to say (blank name/title and location);
/// callers then skip speaking. Never throws: geocoder failures and calls
/// slower than [geocodeBudget] fall back to the text rules.
Future<String> buildAnnouncement(
  AnnounceTarget target,
  AppLocalizations l10n,
  AddressGeocoder geocoder, {
  Duration geocodeBudget = announceGeocodeBudget,
  GeocodedAddress? userArea,
  Future<GeocodedAddress?>? userAreaFuture,
}) async {
  // Marks an error handled even when an early return never awaits the future.
  userAreaFuture?.ignore();
  // [userArea] wins when both are given. The future is awaited only when the
  // suffix is computed, so it runs concurrently with the destination geocode.
  Future<GeocodedAddress?> area() async {
    if (userArea != null) return userArea;
    if (userAreaFuture == null) return null;
    try {
      return await userAreaFuture;
    } on Object {
      return null;
    }
  }

  switch (target) {
    case PlaceAnnounceTarget(:final name):
      final n = name.trim();
      return n.isEmpty ? '' : l10n.announcePlaceName(n);
    case EventAnnounceTarget(:final title, :final location):
      return _eventAnnouncement(
        l10n,
        geocoder,
        geocodeBudget,
        title.trim(),
        location.trim(),
        area,
      );
  }
}

Future<String> _eventAnnouncement(
  AppLocalizations l10n,
  AddressGeocoder geocoder,
  Duration budget,
  String title,
  String location,
  Future<GeocodedAddress?> Function() userArea,
) async {
  if (location.isEmpty) {
    return title.isEmpty ? '' : l10n.announceTitleOnly(title);
  }

  final point = parseCoordinates(location);
  if (point != null) {
    final found = await _guard(
      () => geocoder.reverse(point.lat, point.lng),
      budget,
    );
    final area = found == null
        ? ''
        : shortAddressFromGeocoded(found, streetLevel: true);
    if (area.isEmpty) {
      return title.isEmpty ? '' : l10n.announceTitleOnly(title);
    }
    final spoken = speakableAddress(
      area + outOfAreaSuffix(found, await userArea(), area),
    );
    return title.isEmpty
        ? l10n.announceDestinationAddressOnly(spoken)
        : l10n.announceEventArea(title, spoken);
  }

  final (short, destination) = await _shortEventAddress(
    geocoder,
    budget,
    location,
  );
  return _sentence(
    l10n,
    title: title,
    rawAddress: location,
    short: short,
    suffix: outOfAreaSuffix(destination, await userArea(), short),
  );
}

/// Shared "Heading to {title}, at {address}." / "Heading to {address}." rule.
String _sentence(
  AppLocalizations l10n, {
  required String title,
  required String rawAddress,
  required String short,
  String suffix = '',
}) {
  final spoken = speakableAddress(short + suffix);
  if (title.isEmpty ||
      title.toLowerCase() == rawAddress.toLowerCase() ||
      title.toLowerCase() == short.toLowerCase()) {
    return l10n.announceDestinationAddressOnly(spoken);
  }
  return l10n.announceDestinationNamed(title, spoken);
}

/// The unspoken short address for free-form [location].
///
/// Also returns the geocoded destination when it agreed with the text (for the
/// out-of-area suffix), else null.
Future<(String, GeocodedAddress?)> _shortEventAddress(
  AddressGeocoder geocoder,
  Duration budget,
  String location,
) async {
  final byRules = stripRegionSuffix(location);
  // Venue names and the like ("Zoom", "Conference room") have no digits and
  // would be geocoded to an unrelated place: use the text.
  if (!RegExp(r'\d').hasMatch(location)) return (byRules, null);

  final found = await _guard(() => geocoder.forward(location), budget);
  if (found == null || !_agreesWithText(found, location)) {
    return (byRules, null);
  }

  final cityKnown =
      found.city != null &&
      (_contains(location, found.city!) || _segmentCount(byRules) >= 2);
  final merged = found.copyWith(
    unit: found.unit ?? extractUnit(location),
    city: cityKnown ? found.city : null,
  );
  final short = shortAddressFromGeocoded(merged);
  return (short.isEmpty ? byRules : short, found);
}

/// The geocoder's street (and number) must appear in the text; otherwise it
/// resolved something else and the text is the better source.
bool _agreesWithText(GeocodedAddress g, String text) {
  final street = g.street?.trim() ?? '';
  if (street.isEmpty) return false;
  final lower = text.toLowerCase();
  final words = street
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9À-ɏ]+'))
      .where((w) => w.length >= 3 && !_streetFiller.contains(w))
      .toList();
  if (words.isNotEmpty &&
      !words.any(
        (w) =>
            RegExp('(^|[^0-9a-zÀ-ɏ])${RegExp.escape(w)}(\$|[^0-9a-zÀ-ɏ])')
                .hasMatch(lower),
      )) {
    return false;
  }
  final number = g.streetNumber?.trim() ?? '';
  if (number.isNotEmpty &&
      !RegExp(
        '(^|[^0-9a-z])${RegExp.escape(number.toLowerCase())}(\$|[^0-9a-z])',
      ).hasMatch(lower)) {
    return false;
  }
  return true;
}

const _streetFiller = <String>{
  'street', 'avenue', 'road', 'drive', 'boulevard', 'lane', 'court', //
  'place', 'parkway', 'highway', 'square', 'terrace', 'circle', 'way',
  'north', 'south', 'east', 'west',
};

bool _contains(String text, String part) =>
    text.toLowerCase().contains(part.toLowerCase());

int _segmentCount(String text) =>
    text.split(RegExp(r'[,\n\r]+')).where((s) => s.trim().isNotEmpty).length;

/// Runs a geocoder lookup within [budget]; any error or timeout is `null`.
Future<GeocodedAddress?> _guard(
  Future<GeocodedAddress?> Function() lookup,
  Duration budget,
) async {
  try {
    return await lookup().timeout(budget);
  } on Object {
    return null;
  }
}

/// Sentence for an already-known name and raw address text, no geocoding:
/// "Heading to {address}." when [name] is empty or equals [address]
/// (case-insensitive, after trimming), else "Heading to {name}, at
/// {address}.". The address is rewritten with [speakableAddress] (once).
String destinationAnnouncement(
  AppLocalizations l10n, {
  required String name,
  required String address,
}) {
  final n = name.trim();
  final a = address.trim();
  final spoken = speakableAddress(a);
  if (n.isEmpty || n.toLowerCase() == a.toLowerCase()) {
    return l10n.announceDestinationAddressOnly(spoken);
  }
  return l10n.announceDestinationNamed(n, spoken);
}
