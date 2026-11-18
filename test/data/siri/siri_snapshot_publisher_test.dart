import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(kSiriChannel);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final snapshot = SiriSnapshot(
    updatedAt: DateTime.utc(2026, 11, 15, 8),
    mapsApp: 'appleMaps',
    nextStop: const SiriStop(title: 'Dentist', address: '1 Main', url: 'u1'),
    places: const [SiriPlace(id: 'p1', name: 'Home', url: 'u2')],
  );

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  MethodChannelSiriSnapshotPublisher publisher(TargetPlatform platform) =>
      MethodChannelSiriSnapshotPublisher(platform: platform);

  test('channel name is nmd/siri', () {
    expect(kSiriChannel, 'nmd/siri');
  });

  test(
    'publish on iOS calls publishSnapshot with the contract JSON string',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });

      final result = await publisher(TargetPlatform.iOS).publish(snapshot);

      expect(result.isOk, isTrue);
      expect(calls, hasLength(1));
      expect(calls.single.method, 'publishSnapshot');
      expect(calls.single.arguments, isA<String>());
      expect(
        jsonDecode(calls.single.arguments as String),
        snapshot.toContractJson(),
      );
    },
  );

  test('publish off iOS returns Ok without calling the channel', () async {
    var called = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      called = true;
      return null;
    });

    for (final platform in [
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.fuchsia,
    ]) {
      final result = await publisher(platform).publish(snapshot);
      expect(result.isOk, isTrue, reason: '$platform');
    }

    expect(called, isFalse);
  });

  test(
    'publish with a PlatformException returns unknown with only the code',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'bad_args',
          message: 'secret place name Home',
          details: '1 Main St',
        );
      });

      final result = await publisher(TargetPlatform.iOS).publish(snapshot);

      final failure = result.errorOrNull;
      expect(failure, isA<UnknownFailure>());
      final message = (failure! as UnknownFailure).debugMessage!;
      expect(message, contains('bad_args'));
      expect(message, isNot(contains('Home')));
      expect(message, isNot(contains('Main St')));
    },
  );

  test('publish with no native handler returns notConfigured', () async {
    messenger.setMockMethodCallHandler(channel, null);

    final result = await publisher(TargetPlatform.iOS).publish(snapshot);

    expect(result.errorOrNull, isA<NotConfiguredFailure>());
  });

  test('publish never throws when the channel fails unexpectedly', () async {
    final failing = MethodChannelSiriSnapshotPublisher(
      channel: const MethodChannel('nmd/siri-other'),
      platform: TargetPlatform.iOS,
    );

    final result = await failing.publish(snapshot);

    expect(result.isOk, isFalse);
  });

  group('publishStops (B12-R2)', () {
    final update = SiriStopsUpdate(
      version: 1,
      updatedAt: DateTime.utc(2026, 11, 18, 12),
      nextStop: const SiriStop(title: 'Dentist', url: 'u1'),
      stops: const [SiriStop(title: 'Dentist', url: 'u1')],
      upcomingStops: const [],
    );

    test(
      'B12-R2(a): on iOS sends the contract JSON string as publishStops',
      () async {
        final calls = <MethodCall>[];
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });

        final result = await publisher(TargetPlatform.iOS).publishStops(update);

        expect(result.isOk, isTrue);
        expect(calls, hasLength(1));
        expect(calls.single.method, 'publishStops');
        expect(calls.single.arguments, isA<String>());
        expect(
          jsonDecode(calls.single.arguments as String),
          update.toContractJson(),
        );
      },
    );

    test(
      'B12-R2(b): a PlatformException returns unknown with only the code',
      () async {
        messenger.setMockMethodCallHandler(channel, (call) async {
          throw PlatformException(
            code: 'bad_args',
            message: 'secret place name Dentist',
            details: 'secret address',
          );
        });

        final result = await publisher(TargetPlatform.iOS).publishStops(update);

        final failure = result.errorOrNull;
        expect(failure, isA<UnknownFailure>());
        final message = (failure! as UnknownFailure).debugMessage!;
        expect(message, contains('bad_args'));
        expect(message, isNot(contains('secret')));
        expect(message, isNot(contains('Dentist')));
      },
    );

    test('B12-R2(c): with no native handler returns notConfigured', () async {
      messenger.setMockMethodCallHandler(channel, null);

      final result = await publisher(TargetPlatform.iOS).publishStops(update);

      expect(result.errorOrNull, isA<NotConfiguredFailure>());
    });

    test('B12-R2(d): a channel that throws a StateError returns Err and never '
        'throws', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw StateError('boom');
      });

      final result = await publisher(TargetPlatform.iOS).publishStops(update);

      expect(result.isOk, isFalse);
    });

    test('B12-R2(e): off iOS returns Ok without calling the channel', () async {
      var called = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        called = true;
        return null;
      });

      final result = await publisher(TargetPlatform.android)
          .publishStops(update);

      expect(result.isOk, isTrue);
      expect(called, isFalse);
    });
  });
}
