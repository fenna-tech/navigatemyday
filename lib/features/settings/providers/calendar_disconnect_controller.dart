import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/features/settings/models/calendar_fallback.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

// Hand-written (not `@riverpod`) on purpose: it reads
// `calendarAccountsProvider`, which is hand-written (see build.yaml).

/// What a finished disconnect did: the [source] and the source that became
/// active ([appliedFallback], null when `activeSource` did not change).
class DisconnectOutcome {
  const DisconnectOutcome(this.source, this.appliedFallback);

  final CalendarSource source;
  final CalendarSource? appliedFallback;

  @override
  bool operator ==(Object other) =>
      other is DisconnectOutcome &&
      other.source == source &&
      other.appliedFallback == appliedFallback;

  @override
  int get hashCode => Object.hash(source, appliedFallback);

  @override
  String toString() =>
      'DisconnectOutcome($source, appliedFallback: $appliedFallback)';
}

/// The sources being disconnected right now (R11-R15). Not auto-dispose, so a
/// disconnect keeps running when the page is left.
final calendarDisconnectControllerProvider =
    NotifierProvider<CalendarDisconnectController, Set<CalendarSource>>(
      CalendarDisconnectController.new,
    );

class CalendarDisconnectController extends Notifier<Set<CalendarSource>> {
  @override
  Set<CalendarSource> build() => const {};

  /// Disconnects [source]: forgets it locally (the data layer gives the
  /// remote sign-out 15 s and ignores its failure), then moves `activeSource`
  /// to the fallback of R11-R21 when there is one. Null when [source] is
  /// already being disconnected.
  Future<DisconnectOutcome?> run(CalendarSource source) async {
    if (state.contains(source)) return null;
    state = {...state, source};
    try {
      final fallback = disconnectFallback(
        source: source,
        activeSource: ref.read(
          settingsNotifierProvider.select((s) => s.activeSource),
        ),
        accounts: ref.read(calendarAccountsProvider),
        platform: defaultTargetPlatform,
      );
      // The result is not used: a disconnect always ends locally (R11-R19).
      await ref.read(calendarAccountsProvider.notifier).disconnect(source);
      // The disconnect can take up to 15 s: apply the fallback only when the
      // user did not pick another source meanwhile.
      final stillActive =
          ref.read(settingsNotifierProvider.select((s) => s.activeSource)) ==
          source;
      if (fallback != null && stillActive) {
        ref.read(settingsNotifierProvider.notifier).setActiveSource(fallback);
        return DisconnectOutcome(source, fallback);
      }
      return DisconnectOutcome(source, null);
    } finally {
      if (ref.mounted) state = {...state}..remove(source);
    }
  }
}
