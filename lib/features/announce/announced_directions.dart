import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/announce/announcement_text.dart';
import 'package:navigatemyday/data/announce/destination_announcer.dart';
import 'package:navigatemyday/data/announce/destination_announcer_provider.dart';
import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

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
/// Single-flight: calls made while one is in progress return
/// [AnnouncedOpenResult.busy] without speaking or opening anything.
class AnnouncedDirections {
  AnnouncedDirections(this._announcer, this._launcher);

  final DestinationAnnouncer _announcer;
  final MapsLauncher _launcher;
  bool _inFlight = false;

  Future<AnnouncedOpenResult> open({
    required String name,
    required String address,
    required TravelMode mode,
    required AppSettings settings,
    required AppLocalizations l10n,
  }) async {
    if (_inFlight) return AnnouncedOpenResult.busy;
    _inFlight = true;
    try {
      if (settings.announceDestination) {
        await _announcer.announce(
          destinationAnnouncement(l10n, name: name, address: address),
        );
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
  ),
);
