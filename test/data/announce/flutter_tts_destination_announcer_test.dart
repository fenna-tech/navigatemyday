import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:navigatemyday/data/announce/flutter_tts_destination_announcer.dart';

/// Scripted `flutter_tts` platform side: records every call and lets the test
/// decide when (and how) `speak` finishes.
class _FakeTtsPlatform {
  final List<MethodCall> calls = [];
  final List<Completer<Object?>> speakGates = [];
  Object? Function(MethodCall call)? onCall;

  List<String> get methods => [for (final c in calls) c.method];
  List<Object?> get spoken => [
    for (final c in calls)
      if (c.method == 'speak') c.arguments,
  ];

  Future<Object?>? handle(MethodCall call) {
    calls.add(call);
    final custom = onCall;
    if (custom != null) {
      final r = custom(call);
      if (r != _noOverride) return Future<Object?>.value(r);
    }
    if (call.method == 'speak') {
      final gate = Completer<Object?>();
      speakGates.add(gate);
      return gate.future;
    }
    return Future<Object?>.value(1);
  }
}

const Object _noOverride = Object();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');
  late _FakeTtsPlatform platform;

  setUp(() {
    platform = _FakeTtsPlatform();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, platform.handle);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  FlutterTtsDestinationAnnouncer build({
    Duration timeout = const Duration(seconds: 8),
  }) => FlutterTtsDestinationAnnouncer(tts: FlutterTts(), timeout: timeout);

  Future<void> pump() => Future<void>.delayed(const Duration(milliseconds: 5));

  group('FlutterTtsDestinationAnnouncer.announce', () {
    test('speaks the text and completes when speech completes', () async {
      final announcer = build();
      var done = false;
      final future = announcer.announce('Heading to Home.').then((_) {
        done = true;
      });
      await pump();

      expect(platform.spoken, ['Heading to Home.']);
      expect(done, isFalse, reason: 'still speaking');

      platform.speakGates.single.complete(1);
      await future;
      expect(done, isTrue);
    });

    test('asks the plugin to wait for completion before speaking', () async {
      final announcer = build();
      unawaited(announcer.announce('Hi.'));
      await pump();

      expect(platform.methods, ['stop', 'awaitSpeakCompletion', 'speak']);
      expect(platform.calls[1].arguments, true);
    });

    test('configures once for several announcements', () async {
      final announcer = build();
      for (var i = 0; i < 3; i++) {
        final f = announcer.announce('Hi $i.');
        await pump();
        platform.speakGates.last.complete(1);
        await f;
      }
      expect(
        platform.methods.where((m) => m == 'awaitSpeakCompletion'),
        hasLength(1),
      );
      expect(platform.spoken, ['Hi 0.', 'Hi 1.', 'Hi 2.']);
    });

    test('speaks on an iOS target too (the plugin gates the audio category)', () async {
      // `flutter_tts` only sends the category when the host is iOS, so on the
      // test host the channel sees no `setIosAudioCategory`; speech must work.
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final f = build().announce('Hi.');
      await pump();
      expect(platform.spoken, ['Hi.']);
      platform.speakGates.single.complete(1);
      await expectLater(f, completes);
    });

    test('completes (swallowing it) when speech errors', () async {
      platform.onCall = (call) {
        if (call.method == 'speak') {
          throw PlatformException(code: 'tts_error', message: 'no engine');
        }
        return _noOverride;
      };
      await expectLater(build().announce('Hi.'), completes);
    });

    test('completes after the timeout and stops the speech', () async {
      final announcer = build(timeout: const Duration(milliseconds: 30));
      final watch = Stopwatch()..start();
      await announcer.announce('A very long sentence.');
      watch.stop();

      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      expect(platform.methods.where((m) => m == 'stop'), hasLength(2));
      expect(platform.methods.last, 'stop');
    });

    test('stops the previous announcement before speaking the next', () async {
      final announcer = build();
      unawaited(announcer.announce('First.'));
      await pump();
      unawaited(announcer.announce('Second.'));
      await pump();

      expect(platform.spoken, ['First.', 'Second.']);
      final order = platform.methods;
      final secondSpeak = order.lastIndexOf('speak');
      final lastStop = order.lastIndexOf('stop');
      expect(lastStop, lessThan(secondSpeak));
      expect(order.where((m) => m == 'stop'), hasLength(2));
    });

    test('an old timeout does not stop a newer announcement', () async {
      final announcer = build(timeout: const Duration(milliseconds: 80));
      unawaited(announcer.announce('First.'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final second = announcer.announce('Second.');
      // First times out at ~80 ms, second at ~110 ms.
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(
        platform.methods.where((m) => m == 'stop'),
        hasLength(2),
        reason: 'only the two pre-speak stops so far',
      );
      await second;
      expect(platform.methods.where((m) => m == 'stop'), hasLength(3));
    });

    test('never throws when stop fails', () async {
      platform.onCall = (call) {
        if (call.method == 'stop') {
          throw PlatformException(code: 'stop_failed');
        }
        return _noOverride;
      };
      final f = build().announce('Hi.');
      await pump();
      platform.speakGates.single.complete(1);
      await expectLater(f, completes);
      expect(platform.spoken, ['Hi.']);
    });

    test('still speaks when configuration fails, and retries configuration next time', () async {
      var failures = 1;
      platform.onCall = (call) {
        if (call.method == 'awaitSpeakCompletion' && failures-- > 0) {
          throw PlatformException(code: 'config');
        }
        return _noOverride;
      };
      final announcer = build();
      final first = announcer.announce('One.');
      await pump();
      platform.speakGates.single.complete(1);
      await expectLater(first, completes);

      final f = announcer.announce('Two.');
      await pump();
      platform.speakGates.last.complete(1);
      await f;
      expect(platform.spoken, ['One.', 'Two.']);
      expect(
        platform.methods.where((m) => m == 'awaitSpeakCompletion').length,
        greaterThanOrEqualTo(2),
        reason: 'configuration retried on the next call',
      );
    });

    test('timeout covers a stalled stop step', () async {
      var stops = 0;
      platform.onCall = (call) {
        // Only the first stop stalls; the post-timeout cleanup stop answers.
        if (call.method == 'stop' && stops++ == 0) {
          return Completer<Object?>().future;
        }
        return _noOverride;
      };
      final announcer = build(timeout: const Duration(milliseconds: 50));
      await expectLater(announcer.announce('Hi.'), completes);
      expect(platform.spoken, isEmpty);
    });

    test('completes near the timeout when every stop stalls', () async {
      platform.onCall = (call) {
        if (call.method == 'stop') return Completer<Object?>().future;
        return _noOverride;
      };
      final announcer = build(timeout: const Duration(milliseconds: 50));
      await expectLater(
        announcer.announce('Hi.').timeout(const Duration(seconds: 3)),
        completes,
      );
      expect(platform.spoken, isEmpty);
    });

    test('timeout covers a stalled configure step', () async {
      platform.onCall = (call) {
        if (call.method == 'awaitSpeakCompletion') {
          return Completer<Object?>().future;
        }
        return _noOverride;
      };
      final announcer = build(timeout: const Duration(milliseconds: 50));
      await expectLater(announcer.announce('Hi.'), completes);
      expect(platform.spoken, isEmpty);
    });

    test('never throws when the plugin is missing', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await expectLater(build().announce('Hi.'), completes);
    });
  });
}
