import 'dart:ui' show Locale;

import 'package:navigatemyday/data/announce/announcement_text.dart';
import 'package:navigatemyday/data/announce/current_area_resolver.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

/// Computes the spoken sentences for a Siri/CarPlay snapshot (M12), keyed by
/// [SiriAnnouncementKeys], for `buildSiriSnapshot`'s `announcements`.
///
/// The same sentences as the phone: places say their name only; stops say the
/// title and a short address (geocoded, at most `announceGeocodeBudget` each,
/// all concurrently). Covers the first [carPlayMaxStops] [stops] (Siri's next
/// stop is the first of them), every Siri [places] entry and every CarPlay
/// [carPlaces] entry. Blank sentences are left out. Never throws.
///
/// [l10n] defaults to English (the app is English only).
Future<Map<String, String>> computeSiriAnnouncements({
  required List<HomeStop> stops,
  required List<SavedPlace> places,
  required List<PlaceEntry> carPlaces,
  required AddressGeocoder geocoder,
  AppLocalizations? l10n,
  Duration geocodeBudget = announceGeocodeBudget,
  CurrentAreaResolver? areaResolver,
}) async {
  final strings = l10n ?? lookupAppLocalizations(const Locale('en'));
  final targets = <String, AnnounceTarget>{
    for (final stop in stops.take(carPlayMaxStops))
      SiriAnnouncementKeys.stop(stop.eventId): EventAnnounceTarget(
        stop.title,
        stop.address.trim(),
      ),
    for (final place in places)
      SiriAnnouncementKeys.place(place.id): PlaceAnnounceTarget(place.name),
    for (final entry in carPlaces)
      SiriAnnouncementKeys.carPlace(entry.id): PlaceAnnounceTarget(entry.name),
  };
  final keys = targets.keys.toList();
  // Waits at most 1.5 s; null (no suffix) when unknown.
  final userArea = await areaResolver?.currentAreaWithin();
  final sentences = await Future.wait([
    for (final key in keys)
      _safeBuild(targets[key]!, strings, geocoder, geocodeBudget, userArea),
  ]);
  return {
    for (var i = 0; i < keys.length; i++)
      if (sentences[i].isNotEmpty) keys[i]: sentences[i],
  };
}

Future<String> _safeBuild(
  AnnounceTarget target,
  AppLocalizations l10n,
  AddressGeocoder geocoder,
  Duration budget,
  GeocodedAddress? userArea,
) async {
  try {
    return await buildAnnouncement(
      target,
      l10n,
      geocoder,
      geocodeBudget: budget,
      userArea: userArea,
    );
  } on Object {
    return '';
  }
}
