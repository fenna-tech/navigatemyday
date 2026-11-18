// Shared fakes and sample data for the Announce destination tests (M12).
//
// `fxAnnounceOverrides` replaces the two platform-backed providers (the
// `flutter_tts` announcer and the `geocoding` lookup) with fakes; every
// harness that can reach `announcedDirectionsProvider` or the Siri sync
// includes it, so no test touches the real plugins.
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:navigatemyday/data/announce/destination_announcer.dart';
import 'package:navigatemyday/data/announce/destination_announcer_provider.dart';
import 'package:navigatemyday/data/fakes/fake_destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

/// English strings, as the app uses (English only).
AppLocalizations fxL10n() => lookupAppLocalizations(const Locale('en'));

/// Overrides for the announcer and the geocoder. Both default to fresh fakes
/// (silent announcer, geocoder that finds nothing).
List<Override> fxAnnounceOverrides({
  DestinationAnnouncer? announcer,
  AddressGeocoder? geocoder,
}) => [
  destinationAnnouncerProvider.overrideWithValue(
    announcer ?? FakeDestinationAnnouncer(),
  ),
  addressGeocoderProvider.overrideWithValue(geocoder ?? FakeAddressGeocoder()),
];

/// Result of a forward lookup of "123 Main St, Springfield, IL 62704, USA".
const fxSpringfield = GeocodedAddress(
  streetNumber: '123',
  street: 'Main Street',
  city: 'Springfield',
  province: 'IL',
  postalCode: '62704',
  country: 'United States',
  isoCountryCode: 'US',
);

/// A Vancouver result, as the Android geocoder would give it.
const fxVancouver = GeocodedAddress(
  streetNumber: '1234',
  street: 'Main Street',
  city: 'Vancouver',
  province: 'British Columbia',
  postalCode: 'V6A 2T1',
  country: 'Canada',
  isoCountryCode: 'CA',
);

/// A reverse result for coordinates (an area, no street number).
const fxReverseArea = GeocodedAddress(
  street: 'Oak Avenue',
  city: 'Portland',
  province: 'OR',
  country: 'United States',
);
