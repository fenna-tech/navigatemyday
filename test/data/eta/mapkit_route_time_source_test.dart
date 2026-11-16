import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/eta/mapkit_route_time_source.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

const _from = (latitude: 49.2609, longitude: -123.1139);
const _to = (latitude: 49.3, longitude: -123.0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  void handle(Future<Object?> Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(const MethodChannel('nmd/eta'), (call) {
      calls.add(call);
      return handler(call);
    });
  }

  Future<int?> ask([TravelMode mode = TravelMode.driving]) =>
      MapKitRouteTimeSource().minutes(from: _from, to: _to, mode: mode);

  setUp(() => calls = []);

  tearDown(
    () => messenger.setMockMethodCallHandler(
      const MethodChannel('nmd/eta'),
      null,
    ),
  );

  group('MapKitRouteTimeSource', () {
    test('uses the nmd/eta channel', () {
      expect(MapKitRouteTimeSource.channelName, 'nmd/eta');
    });

    test('sends estimate with the coordinates and the mode name', () async {
      handle((_) async => 12);
      await ask(TravelMode.walking);
      expect(calls.single.method, 'estimate');
      expect(calls.single.arguments, {
        'fromLat': 49.2609,
        'fromLng': -123.1139,
        'toLat': 49.3,
        'toLng': -123.0,
        'mode': 'walking',
      });
    });

    test('sends every mode by its enum name', () async {
      handle((_) async => 1);
      for (final mode in TravelMode.values) {
        await ask(mode);
      }
      expect(
        calls.map((c) => (c.arguments as Map)['mode']),
        TravelMode.values.map((m) => m.name),
      );
    });

    test('an int result is the minutes', () async {
      handle((_) async => 23);
      expect(await ask(), 23);
    });

    test('zero is a valid result', () async {
      handle((_) async => 0);
      expect(await ask(), 0);
    });

    test('a null result is null', () async {
      handle((_) async => null);
      expect(await ask(), isNull);
    });

    for (final value in <Object>[
      '12',
      12.5,
      true,
      <int>[1],
    ]) {
      test('a ${value.runtimeType} result (`$value`) is null', () async {
        handle((_) async => value);
        expect(await ask(), isNull);
      });
    }

    test('a PlatformException is null', () async {
      handle((_) async => throw PlatformException(code: 'NO_ROUTE'));
      expect(await ask(), isNull);
    });

    test('a missing native handler is null', () async {
      // No mock handler: the channel throws MissingPluginException.
      expect(await ask(), isNull);
      expect(calls, isEmpty);
    });

    test('an unexpected error is null', () async {
      handle((_) async => throw StateError('boom'));
      expect(await ask(), isNull);
    });
  });
}
