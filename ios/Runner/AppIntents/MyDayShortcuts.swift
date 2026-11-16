import AppIntents

/// Built-in phrases that work with no setup. Apple requires the app name in each phrase;
/// `.applicationName` also matches the alternative name "My Day" (Info.plist, M9-2).
@available(iOS 18.0, *)
struct MyDayShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: NextStopIntent(),
      phrases: ["Next stop in \(.applicationName)"],
      shortTitle: "Next stop",
      systemImageName: "car.fill"
    )
    AppShortcut(
      intent: GoToPlaceIntent(),
      phrases: ["Go to \(\.$place) with \(.applicationName)"],
      shortTitle: "Go to place",
      systemImageName: "mappin.and.ellipse"
    )
  }
}
