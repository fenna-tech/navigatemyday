import AppIntents
import Foundation

/// "Go to <place> with My Day": opens directions to a saved place in the user's maps app.
/// Runs without launching NavigateMyDay.
@available(iOS 18.0, *)
struct GoToPlaceIntent: AppIntent {
  static let title: LocalizedStringResource = "Go to a place"
  static let description = IntentDescription("Get directions to one of your saved places.")
  static let openAppWhenRun = false

  @Parameter(title: "Place") var place: PlaceEntity

  static var parameterSummary: some ParameterSummary {
    Summary("Go to \(\.$place)")
  }

  init() {}

  init(place: PlaceEntity) {
    self.place = place
  }

  func perform() async throws -> some IntentResult & ProvidesDialog & OpensIntent {
    // Prefer the current snapshot entry (the URL may have been refreshed since the entity was made).
    let snapshot = SiriSnapshotReader.load()
    let current = snapshot?.places.first { $0.id == place.id }
    guard let current, let url = URL(string: current.url) else {
      throw SiriIntentError.placeNotFound
    }
    // With Announce destination on, Siri's reply is the full sentence (said once, by Siri).
    let spoken = snapshot?.spokenAnnouncement(current.announcement) ?? "Heading to \(place.name)."
    return .result(opensIntent: OpenURLIntent(url), dialog: "\(spoken)")
  }
}
