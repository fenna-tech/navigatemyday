import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher.dart';

/// Records every published snapshot and stops update. No sample data.
class FakeSiriSnapshotPublisher implements SiriSnapshotPublisher {
  FakeSiriSnapshotPublisher({this.failure});

  /// When set, [publish] and [publishStops] return this failure (and still records).
  AppFailure? failure;

  final List<SiriSnapshot> published = [];

  final List<SiriStopsUpdate> updates = [];

  SiriSnapshot? get last => published.isEmpty ? null : published.last;

  @override
  Future<Result<void, AppFailure>> publish(SiriSnapshot snapshot) async {
    published.add(snapshot);
    final f = failure;
    return f == null ? const Ok(null) : Err(f);
  }

  @override
  Future<Result<void, AppFailure>> publishStops(SiriStopsUpdate update) async {
    updates.add(update);
    final f = failure;
    return f == null ? const Ok(null) : Err(f);
  }
}
