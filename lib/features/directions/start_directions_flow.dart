import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/announce/announcement_text.dart';
import 'package:navigatemyday/data/announce/current_area_resolver_provider.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder_provider.dart';
import 'package:navigatemyday/features/announce/announced_directions.dart';
import 'package:navigatemyday/features/directions/directions_destination.dart';
import 'package:navigatemyday/features/directions/widgets/directions_handoff_view.dart';
import 'package:navigatemyday/features/directions/widgets/start_directions_sheet.dart';
import 'package:navigatemyday/features/events/event_leave_by.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/home/widgets/home_mode_icon.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

/// How long the sheet waits for the built sentence before showing the base one.
const Duration _sentenceBudget = Duration(seconds: 3);

/// Holds the announce sentence the sheet shows and the hand-off speaks.
///
/// Null while it is being prepared. The first of the built sentence and the
/// 3 s fallback wins; nothing is written after [close].
class _SentenceHolder extends ValueNotifier<String?> {
  _SentenceHolder() : super(null);

  Timer? _timer;
  bool _disposed = false;

  void start({required Future<String> built, required String fallback}) {
    _timer = Timer(_sentenceBudget, () => _set(fallback));
    built.then<void>((s) => _set(s), onError: (Object _) => _set(fallback));
  }

  void _set(String sentence) {
    if (_disposed || value != null) return;
    _timer?.cancel();
    value = sentence;
  }

  /// Stops late results. The notifier itself is not disposed: the sheet's
  /// listener outlives the route's exit animation.
  void close() {
    _disposed = true;
    _timer?.cancel();
  }
}

/// Shows the Starting directions sheet for [destination] and runs the hand-off.
///
/// Open announces the destination (when the setting is on) and opens Maps;
/// Cancel, scrim, swipe, back and Escape do nothing (V-DIR-9). Failure shows an
/// error toast (V-DIR-8).
Future<void> showStartDirections(
  BuildContext context,
  WidgetRef ref,
  DirectionsDestination destination, {
  FocusNode? returnFocusTo,
}) async {
  final settings = ref.read(settingsNotifierProvider);
  final l10n = AppLocalizations.of(context);
  final app = MapsAppPreference.resolve(
    defaultTargetPlatform,
    settings.mapsApp,
  );
  final appName = l10n.mapsAppLabel(app);
  final directions = ref.read(announcedDirectionsProvider);
  final toasts = ref.read(toastControllerProvider);
  final navigator = Navigator.of(context, rootNavigator: true);
  final reduceMotion = MediaQuery.disableAnimationsOf(context);

  final announce = settings.announceDestination;
  final holder = _SentenceHolder();
  if (announce) {
    holder.start(
      built: buildAnnouncement(
        destination.target,
        l10n,
        ref.read(addressGeocoderProvider),
        userAreaFuture: ref
            .read(currentAreaResolverProvider)
            .currentAreaWithin(),
      ),
      fallback: destinationAnnouncement(
        l10n,
        name: destination.title,
        address: destination.address,
      ),
    );
  }

  if (!context.mounted) {
    holder.close();
    return;
  }
  final open = await showAppSheet<bool>(
    context,
    returnFocusTo: returnFocusTo,
    builder: (sheetContext) => _StartDirectionsBody(
      destination: destination,
      settings: settings,
      l10n: l10n,
      mapsAppName: appName,
      sentence: holder,
      onOpen: () => Navigator.of(sheetContext).pop(true),
      onCancel: () => Navigator.of(sheetContext).pop(false),
    ),
  );
  final sentence = holder.value;
  holder.close();
  if (open != true) return;
  if (!context.mounted) return;

  // Read before any await (V-DIR-11).
  final screenReader = MediaQuery.accessibleNavigationOf(context);
  final announcerContext = navigator.context;

  Route<void>? handoff;
  if (announce && !screenReader) {
    handoff = _handoffRoute(
      reduceMotion: reduceMotion,
      builder: (_) => DirectionsHandoffView(
        mapsAppName: appName,
        // A Cancel after the launcher call has started only closes the
        // hand-off view; Maps still opens (cancel is a no-op once launching, V-DIR-6).
        onCancel: () {
          unawaited(directions.cancel());
          _removeIfActive(navigator, handoff);
        },
      ),
    );
    unawaited(navigator.push<void>(handoff));
    A11yAnnouncer.announce(
      announcerContext,
      l10n.directionsOpeningAnnouncement(appName),
    );
  }

  if (screenReader && announce && sentence == null) {
    A11yAnnouncer.announce(
      announcerContext,
      l10n.directionsPreparingAnnouncement,
    );
  }

  final result = await directions.open(
    target: destination.target,
    address: destination.address,
    mode: destination.mode,
    settings: settings,
    l10n: l10n,
    sentence: announce ? sentence : null,
    googlePlaceId: destination.googlePlaceId,
    screenReaderAnnounce: screenReader && announce
        ? (s) => A11yAnnouncer.announce(announcerContext, s)
        : null,
  );

  // No-op when the user's Cancel already removed the hand-off route.
  _removeIfActive(navigator, handoff);

  if (result == AnnouncedOpenResult.failed) {
    if (handoff != null) {
      // Let the pop settle so the error is spoken after the route change.
      await Future<void>.delayed(AppMotion.announceAfterPop);
      if (!navigator.mounted) return;
    }
    toasts.show(kind: AppStatusKind.error, text: l10n.mapsOpenFailed);
  }
}

void _removeIfActive(NavigatorState navigator, Route<void>? route) {
  if (route != null && route.isActive && navigator.mounted) {
    navigator.removeRoute(route);
  }
}

Route<void> _handoffRoute({
  required bool reduceMotion,
  required WidgetBuilder builder,
}) => PageRouteBuilder<void>(
  opaque: true,
  pageBuilder: (context, _, _) => builder(context),
  transitionDuration: reduceMotion ? Duration.zero : AppMotion.medium,
  reverseTransitionDuration: reduceMotion ? Duration.zero : AppMotion.medium,
  transitionsBuilder: (context, animation, _, child) =>
      reduceMotion ? child : FadeTransition(opacity: animation, child: child),
);

/// [StartDirectionsSheet] fed by the destination and the live sentence.
class _StartDirectionsBody extends StatelessWidget {
  const _StartDirectionsBody({
    required this.destination,
    required this.settings,
    required this.l10n,
    required this.mapsAppName,
    required this.sentence,
    required this.onOpen,
    required this.onCancel,
  });

  final DirectionsDestination destination;
  final AppSettings settings;
  final AppLocalizations l10n;
  final String mapsAppName;
  final ValueListenable<String?> sentence;
  final VoidCallback onOpen;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final leaveBy = destination.leaveBy;
    final leaveByTime = leaveBy is LeaveByAt
        ? EventTimeFormat(use24HourTime: settings.use24HourTime)
              .time(leaveBy.at)
        : null;
    return ValueListenableBuilder<String?>(
      valueListenable: sentence,
      builder: (context, text, _) => StartDirectionsSheet(
        title: destination.title,
        address: destination.address,
        modeLabel: l10n.travelModeLabel(destination.mode),
        modeIcon: homeModeIcon(destination.mode),
        etaMinutes: destination.etaMinutes,
        etaPending: destination.etaPending,
        leaveByTime: leaveByTime,
        leaveByNow: leaveBy is LeaveNow,
        showAnnounceLine: settings.announceDestination,
        announceSentence: text,
        mapsAppName: mapsAppName,
        onOpen: onOpen,
        onCancel: onCancel,
      ),
    );
  }
}
