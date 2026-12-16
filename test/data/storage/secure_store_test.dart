import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/storage/device_id_store.dart';
import 'package:navigatemyday/data/storage/secure_store.dart';

void main() {
  group('FakeSecureStore', () {
    test('reads, writes, deletes and lists entries', () async {
      final store = FakeSecureStore({'a': '1'});
      expect(await store.read('a'), '1');
      expect(await store.read('missing'), isNull);
      await store.write('b', '2');
      expect(await store.readAll(), {'a': '1', 'b': '2'});
      await store.delete('a');
      expect(await store.read('a'), isNull);
      expect(store.values, {'b': '2'});
    });

    test('failAll makes every operation throw SecureStoreException', () async {
      final store = FakeSecureStore()..failAll = true;
      await expectLater(store.read('a'), throwsA(isA<SecureStoreException>()));
      await expectLater(
        store.write('a', 'b'),
        throwsA(isA<SecureStoreException>()),
      );
      await expectLater(
        store.delete('a'),
        throwsA(isA<SecureStoreException>()),
      );
      await expectLater(store.readAll(), throwsA(isA<SecureStoreException>()));
    });

    test('failWrites only blocks writes', () async {
      final store = FakeSecureStore({'a': '1'})..failWrites = true;
      expect(await store.read('a'), '1');
      await expectLater(
        store.write('a', 'b'),
        throwsA(isA<SecureStoreException>()),
      );
    });

    test('SecureStoreException text carries no key or value', () {
      expect(
        const SecureStoreException('read').toString(),
        isNot(contains('nmd.')),
      );
    });
  });

  group('DeviceIdStore (G-R52)', () {
    test(
      'creates a UUID v4 on first use and stores it as nmd.deviceID',
      () async {
        final store = FakeSecureStore();
        final id = await DeviceIdStore(store, random: Random(3)).get();
        expect(id, hasLength(36));
        expect(id.length, inInclusiveRange(8, 128));
        expect(store.values['nmd.deviceID'], id);
      },
    );

    test('reuses the stored id and never regenerates it', () async {
      final store = FakeSecureStore({'nmd.deviceID': 'existing-id-1234'});
      expect(await DeviceIdStore(store).get(), 'existing-id-1234');
      expect(await DeviceIdStore(store).get(), 'existing-id-1234');
      expect(store.values, {'nmd.deviceID': 'existing-id-1234'});
    });

    test('concurrent first calls create exactly one id', () async {
      final store = FakeSecureStore();
      final ids = DeviceIdStore(store);
      final results = await Future.wait([ids.get(), ids.get(), ids.get()]);
      expect(results.toSet(), hasLength(1));
    });

    test(
      'two stores on the same secure store share one id on first use',
      () async {
        final store = FakeSecureStore();
        final results = await Future.wait([
          DeviceIdStore(store, random: Random(1)).get(),
          DeviceIdStore(store, random: Random(2)).get(),
        ]);
        expect(results.toSet(), hasLength(1));
        expect(store.values['nmd.deviceID'], results.first);
      },
    );

    test('a broken store throws and a later call retries', () async {
      final store = FakeSecureStore()..failAll = true;
      final ids = DeviceIdStore(store);
      await expectLater(ids.get(), throwsA(isA<SecureStoreException>()));
      store.failAll = false;
      expect(await ids.get(), isNotEmpty);
    });

    test('a failed write does not cache an unsaved id', () async {
      final store = FakeSecureStore()..failWrites = true;
      final ids = DeviceIdStore(store);
      await expectLater(ids.get(), throwsA(isA<SecureStoreException>()));
      expect(store.values, isEmpty);
    });
  });
}
