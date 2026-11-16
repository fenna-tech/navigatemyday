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

  static let supportedVersion = 1

  let version: Int
  let updatedAt: String?
  let mapsApp: String?
  let nextStop: NextStop?
  let places: [Place]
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
