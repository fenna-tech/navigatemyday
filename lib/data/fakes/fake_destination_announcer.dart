import 'dart:async';

import 'package:navigatemyday/data/announce/destination_announcer.dart';

/// Records spoken texts. Completes immediately unless [gated] is true, in
/// which case each call waits for [release] (or [stop]).
class FakeDestinationAnnouncer implements DestinationAnnouncer {
  FakeDestinationAnnouncer({this.gated = false});

  /// When true, [announce] does not complete until [release] or [stop] is
  /// called.
  bool gated;

  /// Texts passed to [announce], in order.
  final List<String> spoken = [];

  /// Number of [stop] calls, whether or not anything was pending.
  int stopCount = 0;

  Completer<void>? _gate;

  @override
  Future<void> announce(String text) {
    spoken.add(text);
    if (!gated) return Future<void>.value();
    return (_gate ??= Completer<void>()).future;
  }

  @override
  Future<void> stop() {
    stopCount++;
    release();
    return Future<void>.value();
  }

  /// Completes the pending gated announcement(s).
  void release() {
    _gate?.complete();
    _gate = null;
  }
}
