import AppIntents

/// A saved place as Siri and Shortcuts see it, read from the snapshot.
@available(iOS 18.0, *)
struct PlaceEntity: AppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Place"
  static let defaultQuery = PlaceEntityQuery()

  var id: String
  var name: String
  var address: String?
  var url: String

  var displayRepresentation: DisplayRepresentation {
    if let address, !address.isEmpty {
      return DisplayRepresentation(title: "\(name)", subtitle: "\(address)")
    }
    return DisplayRepresentation(title: "\(name)")
  }

  init(_ place: SiriSnapshot.Place) {
    id = place.id
    name = place.name
    address = place.address
    url = place.url
  }
}

@available(iOS 18.0, *)
struct PlaceEntityQuery: EntityStringQuery {
  private func allPlaces() -> [PlaceEntity] {
    (SiriSnapshotReader.load()?.places ?? []).map(PlaceEntity.init)
  }

  func entities(for identifiers: [String]) async throws -> [PlaceEntity] {
    allPlaces().filter { identifiers.contains($0.id) }
  }

  func suggestedEntities() async throws -> [PlaceEntity] {
    allPlaces()
  }

  func entities(matching string: String) async throws -> [PlaceEntity] {
    allPlaces().filter {
      $0.name.range(of: string, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }
  }
}
