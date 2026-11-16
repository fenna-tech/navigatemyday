import 'dart:async';

import 'package:navigatemyday/data/announce/destination_announcer.dart';

/// Records spoken texts. Completes immediately unless [gated] is true, in
/// which case each call waits for [release].
class FakeDestinationAnnouncer implements DestinationAnnouncer {
  FakeDestinationAnnouncer({this.gated = false});

  /// When true, [announce] does not complete until [release] is called.
  bool gated;

  /// Texts passed to [announce], in order.
  final List<String> spoken = [];

  Completer<void>? _gate;

  @override
  Future<void> announce(String text) {
    spoken.add(text);
    if (!gated) return Future<void>.value();
    return (_gate ??= Completer<void>()).future;
  }

  /// Completes the pending gated announcement(s).
  void release() {
    _gate?.complete();
    _gate = null;
  }
}
