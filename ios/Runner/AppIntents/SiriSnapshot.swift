import Foundation

/// Read-only view of the Siri snapshot written by the Dart side (M9-3).
/// Stored as a JSON string in `UserDefaults.standard` under `nmd.siri.snapshot`.
/// Swift never builds directions URLs; it only opens the ready-made `url`.
struct SiriSnapshot: Decodable {
  /// `announcement` on every entry type (M12) is optional and lenient: absent, null or the wrong
  /// type decodes to nil, so bad optional data never breaks Siri or CarPlay.
  struct NextStop: Decodable {
    let title: String
    let address: String?
    let url: String
    let announcement: String?
    /// B12: UTC ISO-8601 start and end of the stop. Lenient: absent, null, a wrong type or an
    /// unparseable value is nil, so a bad time never breaks Siri or CarPlay.
    let startsAt: Date?
    let endsAt: Date?

    private enum CodingKeys: String, CodingKey {
      case title, address, url, announcement, startsAt, endsAt
    }

    init(from decoder: Decoder) throws {
      let c = try decoder.container(keyedBy: CodingKeys.self)
      title = try c.decode(String.self, forKey: .title)
      address = try c.decodeIfPresent(String.self, forKey: .address)
      url = try c.decode(String.self, forKey: .url)
      announcement = c.lenientString(forKey: .announcement)
      startsAt = c.lenientDate(forKey: .startsAt)
      endsAt = c.lenientDate(forKey: .endsAt)
    }
  }

  struct Place: Decodable {
    let id: String
    let name: String
    let address: String?
    let url: String
    let announcement: String?

    private enum CodingKeys: String, CodingKey { case id, name, address, url, announcement }

    init(from decoder: Decoder) throws {
      let c = try decoder.container(keyedBy: CodingKeys.self)
      id = try c.decode(String.self, forKey: .id)
      name = try c.decode(String.self, forKey: .name)
      address = try c.decodeIfPresent(String.self, forKey: .address)
      url = try c.decode(String.self, forKey: .url)
      announcement = c.lenientString(forKey: .announcement)
    }
  }

  /// CarPlay rows (M10). `carUrl` is the ready-made handoff URL; Swift never builds URLs.
  struct CarStop: Decodable {
    let title: String
    let address: String?
    let timeLabel: String
    let carUrl: String
    let carFallbackUrl: String?
    let announcement: String?
    /// B12: as on `NextStop`, lenient `Date?`.
    let startsAt: Date?
    let endsAt: Date?

    private enum CodingKeys: String, CodingKey {
      case title, address, timeLabel, carUrl, carFallbackUrl, announcement, startsAt, endsAt
    }

    init(from decoder: Decoder) throws {
      let c = try decoder.container(keyedBy: CodingKeys.self)
      title = try c.decode(String.self, forKey: .title)
      address = try c.decodeIfPresent(String.self, forKey: .address)
      timeLabel = try c.decode(String.self, forKey: .timeLabel)
      carUrl = try c.decode(String.self, forKey: .carUrl)
      carFallbackUrl = try c.decodeIfPresent(String.self, forKey: .carFallbackUrl)
      announcement = c.lenientString(forKey: .announcement)
      startsAt = c.lenientDate(forKey: .startsAt)
      endsAt = c.lenientDate(forKey: .endsAt)
    }
  }

  struct CarPlace: Decodable {
    let id: String
    let name: String
    let address: String?
    let carUrl: String
    let carFallbackUrl: String?
    let announcement: String?

    private enum CodingKeys: String, CodingKey {
      case id, name, address, carUrl, carFallbackUrl, announcement
    }

    init(from decoder: Decoder) throws {
      let c = try decoder.container(keyedBy: CodingKeys.self)
      id = try c.decode(String.self, forKey: .id)
      name = try c.decode(String.self, forKey: .name)
      address = try c.decodeIfPresent(String.self, forKey: .address)
      carUrl = try c.decode(String.self, forKey: .carUrl)
      carFallbackUrl = try c.decodeIfPresent(String.self, forKey: .carFallbackUrl)
      announcement = c.lenientString(forKey: .announcement)
    }
  }

  static let supportedVersion = 1

  let version: Int
  let updatedAt: String?
  let mapsApp: String?
  /// Settings > Announce destination (M12). False when absent or malformed.
  let announce: Bool
  let nextStop: NextStop?
  /// B12: the first Siri stops, in order. Absent or malformed (older snapshots) is `[]`.
  let stops: [NextStop]
  let places: [Place]
  /// Optional, absent in older snapshots. A malformed array decodes to nil so Siri keeps working.
  let upcomingStops: [CarStop]?
  let carPlaces: [CarPlace]?

  private enum CodingKeys: String, CodingKey {
    case version, updatedAt, mapsApp, announce, nextStop, stops, places, upcomingStops, carPlaces
  }

  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    version = try c.decode(Int.self, forKey: .version)
    updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
    mapsApp = try c.decodeIfPresent(String.self, forKey: .mapsApp)
    announce = (try? c.decodeIfPresent(Bool.self, forKey: .announce)) ?? false
    nextStop = try c.decodeIfPresent(NextStop.self, forKey: .nextStop)
    stops = (try? c.decodeIfPresent([NextStop].self, forKey: .stops)) ?? []
    places = try c.decode([Place].self, forKey: .places)
    upcomingStops = try? c.decodeIfPresent([CarStop].self, forKey: .upcomingStops)
    carPlaces = try? c.decodeIfPresent([CarPlace].self, forKey: .carPlaces)
  }
}

extension KeyedDecodingContainer {
  /// An optional string that never fails the decode: absent, null or a wrong type is nil.
  fileprivate func lenientString(forKey key: Key) -> String? {
    (try? decodeIfPresent(String.self, forKey: key)) ?? nil
  }

  /// An optional ISO-8601 time (with or without fractional seconds) that never fails the decode:
  /// absent, null, a wrong type or an unparseable string is nil.
  fileprivate func lenientDate(forKey key: Key) -> Date? {
    guard let text = lenientString(forKey: key) else { return nil }
    return SiriSnapshotDates.parse(text)
  }
}

enum SiriSnapshotDates {
  static func parse(_ text: String) -> Date? {
    let plain = ISO8601DateFormatter()
    plain.formatOptions = [.withInternetDateTime]
    if let date = plain.date(from: text) { return date }
    let fractional = ISO8601DateFormatter()
    fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return fractional.date(from: text)
  }
}

extension SiriSnapshot {
  /// B12: the stop to navigate to at `now`. Candidates are `stops` (else `[nextStop]`); the first
  /// whose `endsAt` is missing or still in the future.
  func currentStop(now: Date) -> NextStop? {
    let candidates = stops.isEmpty ? (nextStop.map { [$0] } ?? []) : stops
    return candidates.first { $0.endsAt == nil || $0.endsAt! > now }
  }

  /// B12: the CarPlay rows without the ones that ended at or before `now` (missing time kept).
  func currentCarStops(now: Date) -> [CarStop] {
    (upcomingStops ?? []).filter { $0.endsAt == nil || $0.endsAt! > now }
  }

  /// The sentence to speak for an entry's `announcement`: only when the setting is on and the
  /// sentence is not blank. Dart builds the text; Swift never composes it.
  func spokenAnnouncement(_ announcement: String?) -> String? {
    guard announce, let text = announcement?.trimmingCharacters(in: .whitespacesAndNewlines),
      !text.isEmpty
    else { return nil }
    return text
  }
}

extension Notification.Name {
  /// Posted on the main thread after a new snapshot is stored.
  static let nmdSiriSnapshotDidChange = Notification.Name("nmd.siri.snapshotDidChange")
}

enum SiriSnapshotReader {
  static let defaultsKey = "nmd.siri.snapshot"

  /// Returns nil when the snapshot is missing, undecodable, or an unknown version.
  static func load() -> SiriSnapshot? {
    guard let json = UserDefaults.standard.string(forKey: defaultsKey),
      let data = json.data(using: .utf8),
      let snapshot = try? JSONDecoder().decode(SiriSnapshot.self, from: data),
      snapshot.version == SiriSnapshot.supportedVersion
    else { return nil }
    return snapshot
  }
}

/// Spoken or shown by Siri when an intent cannot open directions. Thrown (not returned as a
/// dialog result) so `perform()` keeps one opaque return type: a dialog-only result and an
/// `OpenURLIntent` result do not unify.
enum SiriIntentError: Error, CustomLocalizedStringResourceConvertible {
  case noNextStop
  case placeNotFound

  var localizedStringResource: LocalizedStringResource {
    switch self {
    case .noNextStop: return "You have no upcoming stops in My Day."
    case .placeNotFound: return "I couldn't find that place in My Day."
    }
  }
}
