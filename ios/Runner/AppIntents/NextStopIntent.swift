import AppIntents
import Foundation

/// "Next stop in My Day": opens directions to the next stop in the user's maps app.
/// Runs without launching NavigateMyDay.
@available(iOS 18.0, *)
struct NextStopIntent: AppIntent {
  static let title: LocalizedStringResource = "Next stop"
  static let description = IntentDescription("Get directions to your next stop in your maps app.")
  static let openAppWhenRun = false

  func perform() async throws -> some IntentResult & ProvidesDialog & OpensIntent {
    guard let next = SiriSnapshotReader.load()?.nextStop,
      let url = URL(string: next.url)
    else {
      throw SiriIntentError.noNextStop
    }
    return .result(opensIntent: OpenURLIntent(url), dialog: "Heading to \(next.title).")
  }
}
