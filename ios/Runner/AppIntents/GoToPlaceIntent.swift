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
    let current = SiriSnapshotReader.load()?.places.first { $0.id == place.id }
    guard let url = URL(string: current?.url ?? ""), current != nil else {
      throw SiriIntentError.placeNotFound
    }
    return .result(opensIntent: OpenURLIntent(url), dialog: "Heading to \(place.name).")
  }
}
