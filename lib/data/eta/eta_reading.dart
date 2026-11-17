/// What Home (and other readers) know about an ETA right now: still being
/// looked up, a minute value, or not available (M-7, V-HOME-8).
sealed class EtaReading {
  const EtaReading();

  /// The ETA in minutes; null unless this is an [EtaKnown].
  int? get minutes;
}

/// The first lookup for the destination and mode is in flight.
final class EtaPending extends EtaReading {
  const EtaPending();

  @override
  int? get minutes => null;

  @override
  bool operator ==(Object other) => other is EtaPending;

  @override
  int get hashCode => (EtaPending).hashCode;

  @override
  String toString() => 'EtaPending()';
}

/// The estimator answered with [minutes].
final class EtaKnown extends EtaReading {
  const EtaKnown(this.minutes);

  @override
  final int minutes;

  @override
  bool operator ==(Object other) =>
      other is EtaKnown && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(EtaKnown, minutes);

  @override
  String toString() => 'EtaKnown($minutes)';
}

/// No ETA exists: no destination, or the estimator had no estimate.
final class EtaUnavailable extends EtaReading {
  const EtaUnavailable();

  @override
  int? get minutes => null;

  @override
  bool operator ==(Object other) => other is EtaUnavailable;

  @override
  int get hashCode => (EtaUnavailable).hashCode;

  @override
  String toString() => 'EtaUnavailable()';
}
