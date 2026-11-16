import Foundation

/// Read-only view of the Siri snapshot written by the Dart side (M9-3).
/// Stored as a JSON string in `UserDefaults.standard` under `nmd.siri.snapshot`.
/// Swift never builds directions URLs; it only opens the ready-made `url`.
struct SiriSnapshot: Decodable {
  struct NextStop: Decodable {
    let title: String
    let address: String?
    let url: String
  }

  struct Place: Decodable {
    let id: String
    let name: String
    let address: String?
    let url: String
  }

  /// CarPlay rows (M10). `carUrl` is the ready-made handoff URL; Swift never builds URLs.
  struct CarStop: Decodable {
    let title: String
    let address: String?
    let timeLabel: String
    let carUrl: String
    let carFallbackUrl: String?
  }

  struct CarPlace: Decodable {
    let id: String
    let name: String
    let address: String?
    let carUrl: String
    let carFallbackUrl: String?
  }

  static let supportedVersion = 1

  let version: Int
  let updatedAt: String?
  let mapsApp: String?
  let nextStop: NextStop?
  let places: [Place]
  /// Optional, absent in older snapshots. A malformed array decodes to nil so Siri keeps working.
  let upcomingStops: [CarStop]?
  let carPlaces: [CarPlace]?

  private enum CodingKeys: String, CodingKey {
    case version, updatedAt, mapsApp, nextStop, places, upcomingStops, carPlaces
  }

  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    version = try c.decode(Int.self, forKey: .version)
    updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
    mapsApp = try c.decodeIfPresent(String.self, forKey: .mapsApp)
    nextStop = try c.decodeIfPresent(NextStop.self, forKey: .nextStop)
    places = try c.decode([Place].self, forKey: .places)
    upcomingStops = try? c.decodeIfPresent([CarStop].self, forKey: .upcomingStops)
    carPlaces = try? c.decodeIfPresent([CarPlace].self, forKey: .carPlaces)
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
