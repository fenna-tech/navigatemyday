import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/announce/announcement_text.dart';
import 'package:navigatemyday/data/announce/current_area_resolver.dart';
import 'package:navigatemyday/data/announce/current_area_resolver_provider.dart';
import 'package:navigatemyday/data/announce/destination_announcer.dart';
import 'package:navigatemyday/data/announce/destination_announcer_provider.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder_provider.dart';
import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

export 'package:navigatemyday/data/announce/announcement_text.dart'
    show AnnounceTarget, EventAnnounceTarget, PlaceAnnounceTarget;

/// Outcome of [AnnouncedDirections.open].
enum AnnouncedOpenResult {
  /// Maps was opened.
  opened,

  /// Maps could not be opened (callers show their failure copy).
  failed,

  /// Another hand-off is in progress; nothing was spoken or opened.
  busy,
}

/// Speaks the destination (when the setting is on) and then opens Maps.
///
/// The sentence comes from `buildAnnouncement` (which may geocode, at most 3 s)
/// and is spoken for at most 8 s, so Maps opens within about 11 s. With the
/// setting off nothing is built, geocoded or spoken.
///
/// Single-flight: calls made while one is in progress return
/// [AnnouncedOpenResult.busy] without speaking or opening anything.
class AnnouncedDirections {
  AnnouncedDirections(
    this._announcer,
    this._launcher,
    this._geocoder, [
    this._areaResolver,
  ]);

  final DestinationAnnouncer _announcer;
  final MapsLauncher _launcher;
  final AddressGeocoder _geocoder;

  /// The user's current area, for the out-of-area suffix; null: no suffix.
  final CurrentAreaResolver? _areaResolver;
  bool _inFlight = false;

  /// [target] decides what is said; [address] is the raw text handed to the
  /// maps app, unchanged.
  Future<AnnouncedOpenResult> open({
    required AnnounceTarget target,
    required String address,
    required TravelMode mode,
    required AppSettings settings,
    required AppLocalizations l10n,
  }) async {
    if (_inFlight) return AnnouncedOpenResult.busy;
    _inFlight = true;
    try {
      if (settings.announceDestination) {
        // The area lookup runs alongside the destination geocode, so the wait
        // is the longer of the two, not their sum.
        final sentence = await buildAnnouncement(
          target,
          l10n,
          _geocoder,
          userAreaFuture: _areaResolver?.currentAreaWithin(),
        );
        if (sentence.isNotEmpty) await _announcer.announce(sentence);
      }
      final opened = await _launcher.openDirections(
        address: address,
        mode: mode,
        app: settings.mapsApp,
      );
      return opened ? AnnouncedOpenResult.opened : AnnouncedOpenResult.failed;
    } on Object {
      return AnnouncedOpenResult.failed;
    } finally {
      _inFlight = false;
    }
  }
}

// Hand-written (not `@riverpod`) per build.yaml.
final announcedDirectionsProvider = Provider<AnnouncedDirections>(
  (ref) => AnnouncedDirections(
    ref.watch(destinationAnnouncerProvider),
    ref.watch(mapsLauncherProvider),
    ref.watch(addressGeocoderProvider),
    ref.watch(currentAreaResolverProvider),
  ),
);
