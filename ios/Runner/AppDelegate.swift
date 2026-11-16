import Flutter
import UIKit
import UserNotifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // flutter_local_notifications: show and deliver taps for local notifications.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    // workmanager: the BGAppRefresh launch handler must be registered before
    // launch finishes (the identifier is also in Info.plist). The background
    // engine gets the plugins through the registrant callback; the custom
    // EventKit/Siri/ETA channels are not registered there on purpose (the
    // background refresh reads the calendar cache instead).
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "tech.fenna.navigatemyday.refresh",
      earliestBeginInSeconds: NSNumber(value: 30 * 60)
    )
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "EventKitChannel") {
      EventKitChannel.register(with: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SiriSnapshotChannel") {
      SiriSnapshotChannel.register(with: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "EtaChannel") {
      EtaChannel.register(with: registrar.messenger())
    }
  }
}
