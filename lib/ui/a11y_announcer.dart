import 'dart:async';
import 'dart:ui' show FlutterView, TextDirection;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_motion.dart';

/// The only caller of `SemanticsService.sendAnnouncement` in the app
/// (a11y D-2).
///
/// Drops the same message sent again within [AppMotion.announceDedupe], and
/// can delay a message by [AppMotion.announceAfterPop] so it is spoken after a
/// route pop's focus move. At most 3 delayed messages are pending; extras are
/// dropped.
abstract final class A11yAnnouncer {
  static const int _maxPendingDelayed = 3;

  static final Map<String, Timer> _recent = <String, Timer>{};
  static final Set<Timer> _pending = <Timer>{};

  /// Announces [message] politely, or assertively when [assertive] is true.
  static void announce(
    BuildContext context,
    String message, {
    bool assertive = false,
    bool afterRoutePop = false,
  }) {
    if (message.isEmpty || _recent.containsKey(message)) return;
    final view = View.of(context);
    final textDirection = Directionality.of(context);
    if (!afterRoutePop) {
      _send(view, message, textDirection, assertive);
      return;
    }
    if (_pending.length >= _maxPendingDelayed) return;
    // Reserve the dedupe slot now so a repeat while delayed is dropped.
    _markRecent(message);
    late final Timer timer;
    timer = Timer(AppMotion.announceAfterPop, () {
      _pending.remove(timer);
      _sendNow(view, message, textDirection, assertive);
    });
    _pending.add(timer);
  }

  static void _send(
    FlutterView view,
    String message,
    TextDirection textDirection,
    bool assertive,
  ) {
    _markRecent(message);
    _sendNow(view, message, textDirection, assertive);
  }

  static void _sendNow(
    FlutterView view,
    String message,
    TextDirection textDirection,
    bool assertive,
  ) {
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        message,
        textDirection,
        assertiveness: assertive
            ? Assertiveness.assertive
            : Assertiveness.polite,
      ),
    );
  }

  static void _markRecent(String message) {
    _recent[message]?.cancel();
    _recent[message] = Timer(AppMotion.announceDedupe, () {
      _recent.remove(message);
    });
  }

  /// Cancels all timers and clears state.
  @visibleForTesting
  static void reset() {
    for (final timer in _recent.values) {
      timer.cancel();
    }
    for (final timer in _pending) {
      timer.cancel();
    }
    _recent.clear();
    _pending.clear();
  }
}
