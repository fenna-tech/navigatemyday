import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher.dart';

/// Records every published snapshot. No sample data.
class FakeSiriSnapshotPublisher implements SiriSnapshotPublisher {
  FakeSiriSnapshotPublisher({this.failure});

  /// When set, [publish] returns this failure (and still records).
  AppFailure? failure;

  final List<SiriSnapshot> published = [];

  SiriSnapshot? get last => published.isEmpty ? null : published.last;

  @override
  Future<Result<void, AppFailure>> publish(SiriSnapshot snapshot) async {
    published.add(snapshot);
    final f = failure;
    return f == null ? const Ok(null) : Err(f);
  }
}
