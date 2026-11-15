import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';

/// Keeps Home current while it is open (H-R13): schedules one timer for the
/// next moment a stop starts or ends and refreshes [currentNowProvider] when
/// it fires, so an ended stop drops off, the next one is promoted, and the
/// hero headline flips from "Starts at" to "Started" (H-R17).
///
/// The timer is rescheduled whenever [homeStopsProvider] changes and cancelled
/// on dispose. Resume and midnight refreshes are `NowRefresher`'s job; mount
/// both once at the app shell.
class HomeRefresher extends ConsumerStatefulWidget {
  const HomeRefresher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<HomeRefresher> createState() => _HomeRefresherState();
}

class _HomeRefresherState extends ConsumerState<HomeRefresher> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      homeStopsProvider,
      (_, next) => _schedule(next),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _schedule(HomeStopsState state) {
    _timer?.cancel();
    _timer = null;
    // Boundaries after the "now" the stops were computed for; the delay is
    // measured on the clock, so a stale "now" fires immediately.
    final shownNow = ref.read(currentNowProvider);

    DateTime? next;
    for (final stop in state.stops) {
      for (final boundary in [stop.startsAt, stop.endsAt]) {
        if (!boundary.isAfter(shownNow)) continue;
        if (next == null || boundary.isBefore(next)) next = boundary;
      }
    }
    if (next == null) return;
    _timer = Timer(next.difference(ref.read(clockProvider).now()), _fire);
  }

  void _fire() {
    if (!mounted) return;
    ref.read(currentNowProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
