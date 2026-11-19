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
    let snapshot = SiriSnapshotReader.load()
    guard let next = snapshot?.currentStop(now: Date()), let url = URL(string: next.url) else {
      throw SiriIntentError.noNextStop
    }
    // With Announce destination on, Siri's reply is the full sentence (Siri's own voice, said
    // once; no separate speech here). Otherwise the short form.
    let spoken = snapshot?.spokenAnnouncement(next.announcement) ?? "Heading to \(next.title)."
    return .result(opensIntent: OpenURLIntent(url), dialog: "\(spoken)")
  }
}
