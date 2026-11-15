import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_error_mapper.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/storage/secure_store.dart';

void main() {
  final options = RequestOptions(path: '/x');

  DioException dio(DioExceptionType type, {Object? error}) =>
      DioException(requestOptions: options, type: type, error: error);

  test('timeouts map to TimeoutFailure', () {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    ]) {
      expect(mapGroupsError(dio(type)), isA<TimeoutFailure>());
    }
  });

  test('connection errors and socket exceptions map to OfflineFailure', () {
    expect(
      mapGroupsError(dio(DioExceptionType.connectionError)),
      isA<OfflineFailure>(),
    );
    expect(
      mapGroupsError(
        dio(DioExceptionType.unknown, error: const SocketException('x')),
      ),
      isA<OfflineFailure>(),
    );
    expect(
      mapGroupsError(const SocketException('down')),
      isA<OfflineFailure>(),
    );
  });

  test('TLS problems and cancellation map to UnknownFailure', () {
    expect(
      mapGroupsError(dio(DioExceptionType.badCertificate)),
      isA<UnknownFailure>(),
    );
    expect(mapGroupsError(dio(DioExceptionType.cancel)), isA<UnknownFailure>());
    expect(
      mapGroupsError(const HandshakeException('tls')),
      isA<UnknownFailure>(),
    );
  });

  test('parse errors map to InvalidResponseFailure', () {
    expect(
      mapGroupsError(const FormatException('bad')),
      isA<InvalidResponseFailure>(),
    );
    expect(mapGroupsError(TypeError()), isA<InvalidResponseFailure>());
    expect(
      mapGroupsError(
        dio(DioExceptionType.unknown, error: const FormatException('x')),
      ),
      isA<InvalidResponseFailure>(),
    );
  });

  test('storage and missing-token errors, also wrapped by dio', () {
    expect(
      mapGroupsError(const SecureStoreException('read')),
      isA<StorageFailure>(),
    );
    expect(
      mapGroupsError(
        dio(DioExceptionType.unknown, error: const SecureStoreException('w')),
      ),
      isA<StorageFailure>(),
    );
    expect(
      mapGroupsError(
        dio(DioExceptionType.unknown, error: const MissingTokenException()),
      ),
      isA<UnauthorizedFailure>(),
    );
  });

  test('anything else is UnknownFailure and keeps only the type name', () {
    final failure = mapGroupsError(StateError('contains a secret name'));
    expect(failure, isA<UnknownFailure>());
    expect(failure.debugMessage, 'StateError');
  });

  test('an existing AppFailure passes through', () {
    const failure = AppFailure.gone();
    expect(identical(mapGroupsError(failure), failure), isTrue);
  });

  test('toString has the kind and status but no server text', () {
    const failure = AppFailure.server(
      statusCode: 500,
      debugMessage: 'Alice Smith was removed',
    );
    expect(failure.toString(), 'ServerFailure(500)');
  });

  test('a token in a malformed body never reaches debugMessage', () {
    const secret = 'tok-SECRET-123';
    Object? caught;
    try {
      // FormatException with a source snippet, like jsonDecode produces.
      throw const FormatException('Unexpected character', secret, 3);
    } catch (e) {
      caught = e;
    }
    for (final error in [
      caught,
      dio(DioExceptionType.unknown, error: caught),
      const SecureStoreException('read', 'cause with $secret'),
      HandshakeException('tls $secret'),
    ]) {
      final failure = mapGroupsError(error);
      expect(failure.debugMessage ?? '', isNot(contains(secret)));
      expect(failure.toString(), isNot(contains(secret)));
    }
  });

  group('Result', () {
    test('Ok and Err expose value, error and fold', () {
      const Result<int, String> ok = Ok(1);
      const Result<int, String> err = Err('no');
      expect(ok.isOk, isTrue);
      expect(err.isErr, isTrue);
      expect(ok.valueOrNull, 1);
      expect(err.valueOrNull, isNull);
      expect(err.errorOrNull, 'no');
      expect(ok.when(ok: (v) => 'v$v', err: (e) => e), 'v1');
      expect(err.when(ok: (v) => 'v$v', err: (e) => e), 'no');
      expect(ok.map((v) => v + 1), const Ok<int, String>(2));
      expect(err.map((v) => v + 1), const Err<int, String>('no'));
    });
  });
}
