import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/storage/secure_store.dart';

part 'secure_store_provider.g.dart';

/// The app's [SecureStore] (Keychain / Keystore).
///
/// The app root must override this with a `FlutterSecureStore`; tests
/// override it with a `FakeSecureStore`. It is not wired here because the
/// Flutter plugin cannot be imported from a Riverpod generator input (see
/// `build.yaml`). There is deliberately no in-memory default: a silent
/// fallback would lose the device id and tokens on every restart.
@Riverpod(keepAlive: true)
SecureStore secureStore(Ref ref) => throw StateError(
  'secureStoreProvider must be overridden at the app root '
  '(FlutterSecureStore) or in tests (FakeSecureStore).',
);
