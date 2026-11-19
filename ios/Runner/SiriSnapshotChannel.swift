import Flutter
import UIKit

/// Siri snapshot store: a thin method channel (`nmd/siri`). The Dart side is
/// `lib/data/siri/siri_snapshot_publisher.dart`; keep the two in step.
///
/// `publishSnapshot` takes the JSON string (contract: `docs/integrations/siri.md`),
/// stores it in `UserDefaults.standard` under `nmd.siri.snapshot` (read by
/// `AppIntents/SiriSnapshot.swift`), and on iOS 18+ refreshes the App Shortcut
/// parameters so new place names reach Siri. The result is nil.
/// A non-string argument is `FlutterError(code: "bad_args")`.
///
/// `publishStops` (B12, also called from the background engine) takes the JSON of a stops-only
/// update and merges it into the stored snapshot (`merge`): only `updatedAt`, `nextStop`, `stops`
/// and `upcomingStops` change. With no usable stored snapshot the update is ignored (result nil).
final class SiriSnapshotChannel {
  static let channelName = "nmd/siri"

  /// Keys a stops update replaces in the stored snapshot; every other stored key is kept.
  private static let stopsKeys = ["updatedAt", "nextStop", "stops", "upcomingStops"]

  /// Pure merge of a stops update into the stored snapshot JSON. Nil when there is nothing to
  /// merge into (no stored snapshot, unreadable, or another version) or the update is not a JSON
  /// object.
  static func merge(stored: String?, update: String) -> String? {
    guard let stored,
      let storedObject = jsonObject(stored),
      (storedObject["version"] as? Int) == SiriSnapshot.supportedVersion,
      let updateObject = jsonObject(update)
    else { return nil }
    var merged = storedObject
    for key in stopsKeys { merged[key] = updateObject[key] }
    guard JSONSerialization.isValidJSONObject(merged),
      let data = try? JSONSerialization.data(withJSONObject: merged),
      let text = String(data: data, encoding: .utf8)
    else { return nil }
    return text
  }

  private static func jsonObject(_ text: String) -> [String: Any]? {
    guard let data = text.data(using: .utf8) else { return nil }
    return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
  }

  private static func didStore() {
    if #available(iOS 18.0, *) {
      MyDayShortcuts.updateAppShortcutParameters()
    }
    DispatchQueue.main.async {
      NotificationCenter.default.post(name: .nmdSiriSnapshotDidChange, object: nil)
    }
  }

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "publishSnapshot":
        guard let json = call.arguments as? String, !json.isEmpty else {
          result(FlutterError(code: "bad_args", message: "publishSnapshot needs a JSON string", details: nil))
          return
        }
        UserDefaults.standard.set(json, forKey: SiriSnapshotReader.defaultsKey)
        didStore()
        result(nil)
      case "publishStops":
        guard let json = call.arguments as? String, !json.isEmpty, jsonObject(json) != nil else {
          result(FlutterError(code: "bad_args", message: "publishStops needs a JSON object string", details: nil))
          return
        }
        let stored = UserDefaults.standard.string(forKey: SiriSnapshotReader.defaultsKey)
        guard let merged = merge(stored: stored, update: json) else {
          result(nil)
          return
        }
        UserDefaults.standard.set(merged, forKey: SiriSnapshotReader.defaultsKey)
        didStore()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
