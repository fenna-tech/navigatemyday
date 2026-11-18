import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';

void main() {
  test('T1: noProviderRetry returns null for every attempt', () {
    expect(noProviderRetry(0, Exception()), isNull);
    expect(noProviderRetry(5, StateError('x')), isNull);
  });

  test('T2: a provider error is not retried', () async {
    var builds = 0;
    final failing = FutureProvider<int>((ref) {
      builds++;
      // Not an Error: riverpod 3's default retry skips Errors.
      throw Exception('boom');
    });
    final container = ProviderContainer(retry: noProviderRetry);
    addTearDown(container.dispose);

    container.listen(failing, (_, _) {});
    // Riverpod 3's default retries fire at 200 ms and 400 ms; wait past both.
    await Future<void>.delayed(const Duration(seconds: 1));

    expect(builds, 1);
    expect(container.read(failing).hasError, isTrue);
  });
}
