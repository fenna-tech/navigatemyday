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
final class SiriSnapshotChannel {
  static let channelName = "nmd/siri"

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
        if #available(iOS 18.0, *) {
          MyDayShortcuts.updateAppShortcutParameters()
        }
        DispatchQueue.main.async {
          NotificationCenter.default.post(name: .nmdSiriSnapshotDidChange, object: nil)
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
