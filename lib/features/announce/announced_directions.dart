import 'dart:async';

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

  /// [AnnouncedDirections.cancel] ended the hand-off before Maps was launched.
  cancelled,
}

/// Where an in-flight hand-off is. Only [preparing] and [speaking] can be
/// cancelled; [launching] starts synchronously with the launcher call.
enum _Phase { preparing, speaking, launching }

/// State of the one hand-off in progress.
class _Flight {
  _Phase phase = _Phase.preparing;
  bool cancelled = false;

  /// Completes when the flight is cancelled, to wake an awaited step.
  final Completer<void> signal = Completer<void>();
}

/// Speaks the destination (when the setting is on) and then opens Maps.
///
/// The sentence comes from `buildAnnouncement` (which may geocode, at most 3 s)
/// and is spoken for at most 8 s, so Maps opens within about 11 s. With the
/// setting off nothing is built, geocoded or spoken. With a screen reader
/// running the caller passes `screenReaderAnnounce` instead: the app's TTS is
/// not used and Maps opens without waiting.
///
/// Single-flight: calls made while one is in progress return
/// [AnnouncedOpenResult.busy] without speaking or opening anything.
/// [cancel] ends the in-flight call before the launch with
/// [AnnouncedOpenResult.cancelled].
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
  _Flight? _flight;

  /// Whether an [open] call is running (until it returns, cancelled or not).
  bool get isInFlight => _flight != null;

  /// [target] decides what is said; [address] is the raw text handed to the
  /// maps app, unchanged, with [googlePlaceId] when the place has one.
  ///
  /// [sentence] is the already-built sentence (the one the sheet displayed);
  /// when null and the setting is on it is built from [target]. An empty
  /// sentence is not spoken.
  ///
  /// [screenReaderAnnounce], when non-null, replaces the app's TTS (V-DIR-11):
  /// it is called once with the sentence (never when empty) and Maps then opens
  /// without waiting. Ignored when the setting is off.
  Future<AnnouncedOpenResult> open({
    required AnnounceTarget target,
    required String address,
    required TravelMode mode,
    required AppSettings settings,
    required AppLocalizations l10n,
    String? sentence,
    void Function(String sentence)? screenReaderAnnounce,
    String? googlePlaceId,
  }) async {
    if (_flight != null) return AnnouncedOpenResult.busy;
    final flight = _flight = _Flight();
    try {
      if (settings.announceDestination) {
        // The area lookup runs alongside the destination geocode, so the wait
        // is the longer of the two, not their sum.
        final String? text =
            sentence ??
            await Future.any<String?>([
              buildAnnouncement(
                target,
                l10n,
                _geocoder,
                userAreaFuture: _areaResolver?.currentAreaWithin(),
              ),
              flight.signal.future.then<String?>((_) => null),
            ]);
        if (flight.cancelled || text == null) {
          return AnnouncedOpenResult.cancelled;
        }
        if (text.isNotEmpty) {
          if (screenReaderAnnounce != null) {
            _tell(screenReaderAnnounce, text);
          } else {
            flight.phase = _Phase.speaking;
            // `stop` makes the announcement complete; the signal covers an
            // announcer that does not honor that promptly.
            await Future.any<void>([
              _announcer.announce(text),
              flight.signal.future,
            ]);
            if (flight.cancelled) return AnnouncedOpenResult.cancelled;
          }
        }
      }
      if (flight.cancelled) return AnnouncedOpenResult.cancelled;
      // From here on `cancel` is a no-op: no await between this and the call.
      flight.phase = _Phase.launching;
      final opened = await _launcher.openDirections(
        address: address,
        mode: mode,
        app: settings.mapsApp,
        autoStart: settings.autoStartNavigation,
        googlePlaceId: googlePlaceId,
      );
      return opened ? AnnouncedOpenResult.opened : AnnouncedOpenResult.failed;
    } on Object {
      return flight.cancelled && flight.phase != _Phase.launching
          ? AnnouncedOpenResult.cancelled
          : AnnouncedOpenResult.failed;
    } finally {
      _flight = null;
    }
  }

  /// Cancels the in-flight [open] (V-DIR-6): stops speech and keeps Maps from
  /// launching; that [open] call returns [AnnouncedOpenResult.cancelled].
  ///
  /// A no-op when nothing is in flight, when already cancelled, or when the
  /// launcher call has started.
  Future<void> cancel() async {
    final flight = _flight;
    if (flight == null ||
        flight.cancelled ||
        flight.phase == _Phase.launching) {
      return;
    }
    final wasSpeaking = flight.phase == _Phase.speaking;
    flight.cancelled = true;
    if (!flight.signal.isCompleted) flight.signal.complete();
    if (!wasSpeaking) return; // Nothing has been spoken yet.
    try {
      await _announcer.stop();
    } on Object {
      // The hand-off is cancelled either way.
    }
  }

  /// Hands [sentence] to the screen reader; a failing callback must not keep
  /// Maps from opening.
  void _tell(void Function(String) announce, String sentence) {
    try {
      announce(sentence);
    } on Object {
      // Same as the TTS path: announcing is best effort.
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
