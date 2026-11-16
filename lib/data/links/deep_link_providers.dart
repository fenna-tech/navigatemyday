import 'package:riverpod/riverpod.dart';

import 'deep_link_source.dart';

/// The source of invite links. `main()` overrides it with the plugin-backed
/// source; tests override it with a fake. Hand-written, not generated (see
/// `build.yaml`).
final deepLinkSourceProvider = Provider<DeepLinkSource>(
  (ref) => const NoDeepLinkSource(),
);

/// A join code from an invite link that the Groups hub has not applied yet.
final pendingJoinCodeProvider =
    NotifierProvider<PendingJoinCodeNotifier, String?>(
      PendingJoinCodeNotifier.new,
    );

class PendingJoinCodeNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  /// Stores a code from a link, replacing any earlier unapplied one.
  void offer(String code) => state = code;

  /// Returns the pending code and clears it.
  String? consume() {
    final code = state;
    state = null;
    return code;
  }
}
