import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/siri/siri_snapshot_publisher.dart';

// Hand-written (not `@riverpod`) on purpose: the publisher imports
// `package:flutter/services.dart`, which crashes riverpod_generator's analyzer
// (see build.yaml).

/// The [SiriSnapshotPublisher]. Tests override it with
/// `FakeSiriSnapshotPublisher`.
final siriSnapshotPublisherProvider = Provider<SiriSnapshotPublisher>(
  (ref) => MethodChannelSiriSnapshotPublisher(),
);
