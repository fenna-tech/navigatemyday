import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/clock_providers.dart';

/// Keeps the Events "now" current (R28): refreshes [currentNowProvider] when
/// the app resumes and at the next local midnight, then reschedules.
///
/// The midnight timer is computed from [clockProvider] and cancelled on
/// dispose, along with the lifecycle observer.
class NowRefresher extends ConsumerStatefulWidget {
  const NowRefresher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NowRefresher> createState() => _NowRefresherState();
}

class _NowRefresherState extends ConsumerState<NowRefresher>
    with WidgetsBindingObserver {
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightRefresh();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    ref.read(currentNowProvider.notifier).refresh();
    _scheduleMidnightRefresh();
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = ref.read(clockProvider).now().toLocal();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(nextMidnight.difference(now), _refresh);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
