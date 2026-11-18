import 'package:flutter_riverpod/misc.dart' show Override;

/// Keeps only the last override per provider.
///
/// Riverpod 2 let a later override replace an earlier one for the same
/// provider, which the test harnesses rely on (defaults first, the test's own
/// overrides last). Riverpod 3 asserts on duplicates, so the harnesses pass
/// their list through here to keep the same "last one wins" behavior.
List<Override> dedupeOverrides(Iterable<Override> overrides) {
  final byOrigin = <Object, Override>{};
  for (final o in overrides) {
    byOrigin.remove(o.origin);
    byOrigin[o.origin] = o;
  }
  return byOrigin.values.toList();
}
