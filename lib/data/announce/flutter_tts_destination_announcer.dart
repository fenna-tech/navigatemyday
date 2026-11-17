import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:navigatemyday/data/announce/destination_announcer.dart';

/// [DestinationAnnouncer] on `flutter_tts`. The plugin stays behind this class.
///
/// Uses the system default language and voice. Never blocks longer than
/// [timeout]; errors are swallowed (logged with `debugPrint`, no text).
class FlutterTtsDestinationAnnouncer implements DestinationAnnouncer {
  FlutterTtsDestinationAnnouncer({
    FlutterTts? tts,
    this.timeout = const Duration(seconds: 8),
  }) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  /// Longest an [announce] call may take.
  final Duration timeout;

  bool _configured = false;
  int _generation = 0;

  Future<void> _configure() async {
    if (_configured) return;
    try {
      await _configureOnce();
      _configured = true;
    } catch (e) {
      debugPrint('DestinationAnnouncer: setup failed (${e.runtimeType})');
    }
  }

  Future<void> _configureOnce() async {
    await _tts.awaitSpeakCompletion(true);
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.duckOthers,
        IosTextToSpeechAudioCategoryOptions
            .interruptSpokenAudioAndMixWithOthers,
      ], IosTextToSpeechAudioMode.voicePrompt);
    }
  }

  Future<void> _stopQuietly() async {
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('DestinationAnnouncer: stop failed (${e.runtimeType})');
    }
  }

  /// One completer per announce in progress; [stop] completes them all.
  final Set<Completer<void>> _interrupts = {};

  @override
  Future<void> stop() async {
    if (_interrupts.isEmpty) return;
    // Completed synchronously so pending announce futures finish promptly and
    // an announce still in its setup steps skips `speak`.
    final pending = List<Completer<void>>.of(_interrupts);
    _interrupts.clear();
    for (final c in pending) {
      if (!c.isCompleted) c.complete();
    }
    try {
      await _stopQuietly().timeout(const Duration(seconds: 1));
    } on TimeoutException {
      debugPrint('DestinationAnnouncer: stop timed out');
    }
  }

  @override
  Future<void> announce(String text) async {
    final id = ++_generation;
    final interrupt = Completer<void>();
    _interrupts.add(interrupt);
    try {
      await Future.any<void>([
        () async {
          await _stopQuietly();
          await _configure();
          if (interrupt.isCompleted) return;
          await _tts.speak(text);
        }(),
        interrupt.future,
      ]).timeout(timeout);
    } on TimeoutException {
      debugPrint('DestinationAnnouncer: timed out');
      // The cleanup stop gets its own short bound so a stalled platform stop
      // cannot keep announce() from completing.
      if (id == _generation) {
        try {
          await _stopQuietly().timeout(const Duration(seconds: 1));
        } on TimeoutException {
          debugPrint('DestinationAnnouncer: cleanup stop timed out');
        }
      }
    } catch (e) {
      debugPrint('DestinationAnnouncer: speech failed (${e.runtimeType})');
    } finally {
      _interrupts.remove(interrupt);
      // An abandoned setup step (timeout) must not start speaking later.
      if (!interrupt.isCompleted) interrupt.complete();
    }
  }
}
