import XCTest
@testable import Runner

/// B12-R5..R7: which stop Siri and CarPlay use at a given time, and how a
/// background publish merges into the stored snapshot. Pure functions over the
/// snapshot JSON, so no UserDefaults, no Flutter engine.
final class SiriSnapshotSelectionTests: XCTestCase {

  /// 2026-11-18T12:00:00Z, the `now` of every selection case.
  private let now: Date = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter.date(from: "2026-11-18T12:00:00Z")!
  }()

  private func decode(_ json: String) throws -> SiriSnapshot {
    try JSONDecoder().decode(SiriSnapshot.self, from: Data(json.utf8))
  }

  private func quoted(_ value: String) -> String {
    "\"\(value)\""
  }

  /// One Siri stop as JSON text. `endsAt` is a raw JSON value (a quoted time,
  /// `null`, or anything else for the malformed cases).
  private func stop(_ title: String, endsAt: String = "null") -> String {
    #"{"title":"\#(title)","address":null,"url":"https://maps.test/\#(title)","announcement":null,"startsAt":null,"endsAt":\#(endsAt)}"#
  }

  /// One CarPlay row as JSON text; `endsAt` as for `stop`.
  private func carStop(_ title: String, endsAt: String = "null") -> String {
    #"{"title":"\#(title)","address":null,"timeLabel":"9:00 AM","carUrl":"car://\#(title)","carFallbackUrl":null,"announcement":null,"startsAt":null,"endsAt":\#(endsAt)}"#
  }

  /// A version 1 snapshot. `nextStop`, `stops` and `upcomingStops` are raw JSON
  /// values; a nil `stops` or `upcomingStops` leaves the key out (older writers).
  private func snapshotJSON(
    nextStop: String = "null",
    stops: String? = nil,
    upcomingStops: String? = nil
  ) -> String {
    var fields = [
      #""version":1"#,
      #""updatedAt":"2026-11-18T11:00:00Z""#,
      #""mapsApp":"appleMaps""#,
      #""announce":false"#,
      #""nextStop":\#(nextStop)"#,
      #""places":[]"#,
    ]
    if let stops = stops { fields.append(#""stops":\#(stops)"#) }
    if let upcomingStops = upcomingStops { fields.append(#""upcomingStops":\#(upcomingStops)"#) }
    fields.append(#""carPlaces":[]"#)
    return "{" + fields.joined(separator: ",") + "}"
  }

  // MARK: - B12-R5 currentStop(now:)

  func testB12R5_currentStopSkipsEnded() throws {
    // An endsAt exactly at now counts as ended; a stop ending after now is kept.
    let ended = try decode(snapshotJSON(stops: "[\(stop("Ended exact", endsAt: quoted("2026-11-18T12:00:00Z"))),"
      + "\(stop("Ended early", endsAt: quoted("2026-11-18T11:59:00Z"))),"
      + "\(stop("Future", endsAt: quoted("2026-11-18T13:00:00Z")))]"))
    XCTAssertEqual(ended.currentStop(now: now)?.title, "Future")

    // Every stop ended: nothing to navigate to (the caller throws noNextStop).
    let allEnded = try decode(snapshotJSON(stops: "[\(stop("Old", endsAt: quoted("2026-11-18T11:30:00Z")))]"))
    XCTAssertNil(allEnded.currentStop(now: now))

    // Empty stops fall back to nextStop, which is kept while it runs...
    let emptyStops = try decode(snapshotJSON(
      nextStop: stop("Next", endsAt: quoted("2026-11-18T13:00:00Z")),
      stops: "[]"))
    XCTAssertEqual(emptyStops.currentStop(now: now)?.title, "Next")

    // ...and dropped once it ended, with no stops array at all.
    let endedNext = try decode(snapshotJSON(
      nextStop: stop("Next", endsAt: quoted("2026-11-18T11:30:00Z"))))
    XCTAssertNil(endedNext.currentStop(now: now))
  }

  func testB12R5_currentStopFallsBackWhenTimesMissing() throws {
    // A stop with no endsAt is kept, so it is the one returned.
    let missing = try decode(snapshotJSON(stops: "[\(stop("No times")),"
      + "\(stop("Later", endsAt: quoted("2026-11-18T13:00:00Z")))]"))
    XCTAssertEqual(missing.currentStop(now: now)?.title, "No times")

    // A snapshot from before the times existed: nextStop is used.
    let legacy = try decode(#"{"version":1,"updatedAt":"2026-11-18T11:00:00Z","mapsApp":"appleMaps","nextStop":{"title":"Legacy","address":null,"url":"https://maps.test/legacy"},"places":[]}"#)
    XCTAssertEqual(legacy.currentStop(now: now)?.title, "Legacy")

    // A malformed endsAt decodes, is treated as missing, and the stop is kept.
    let text = try decode(snapshotJSON(stops: "[\(stop("Bogus", endsAt: quoted("bogus")))]"))
    XCTAssertEqual(text.currentStop(now: now)?.title, "Bogus")
    let number = try decode(snapshotJSON(stops: "[\(stop("Number", endsAt: "42"))]"))
    XCTAssertEqual(number.currentStop(now: now)?.title, "Number")
  }

  // MARK: - B12-R6 currentCarStops(now:)

  func testB12R6_currentCarStopsDropsEnded() throws {
    // Ended rows (before now, and exactly at now) are dropped; the rest keep
    // their order, including rows with no time and malformed times.
    let mixed = try decode(snapshotJSON(upcomingStops: "["
      + "\(carStop("Ended early", endsAt: quoted("2026-11-18T11:59:00Z"))),"
      + "\(carStop("Ended exact", endsAt: quoted("2026-11-18T12:00:00Z"))),"
      + "\(carStop("Future", endsAt: quoted("2026-11-18T13:00:00Z"))),"
      + "\(carStop("No end")),"
      + "\(carStop("Bad", endsAt: quoted("bogus")))]"))
    XCTAssertEqual(mixed.currentCarStops(now: now).map { $0.title },
                   ["Future", "No end", "Bad"])

    // All ended, and upcomingStops absent, both give an empty list.
    let allEnded = try decode(snapshotJSON(upcomingStops: "[\(carStop("Old", endsAt: quoted("2026-11-18T11:00:00Z")))]"))
    XCTAssertTrue(allEnded.currentCarStops(now: now).isEmpty)
    let absent = try decode(snapshotJSON())
    XCTAssertTrue(absent.currentCarStops(now: now).isEmpty)
  }

  // MARK: - B12-R7 SiriSnapshotChannel.merge(stored:update:)

  func testB12R7_mergeKeepsOtherKeysAndReplacesSchedule() throws {
    let stored = snapshotJSON(
      nextStop: stop("Old"),
      stops: "[\(stop("Old"))]",
      upcomingStops: "[\(carStop("OldCar"))]")
    // The stored snapshot's places, carPlaces, mapsApp and announce must
    // survive the update (the update carries none of them).
    let storedWithKeys = stored
      .replacingOccurrences(of: #""places":[]"#,
        with: #""places":[{"id":"p1","name":"Home","address":null,"url":"https://maps.test/home","announcement":null}]"#)
      .replacingOccurrences(of: #""announce":false"#, with: #""announce":true"#)
      .replacingOccurrences(of: #""mapsApp":"appleMaps""#, with: #""mapsApp":"googleMaps""#)
      .replacingOccurrences(of: #""carPlaces":[]"#,
        with: #""carPlaces":[{"id":"c1","name":"Clinic","address":null,"carUrl":"car://clinic","carFallbackUrl":null,"announcement":null}]"#)
    let update = #"{"version":1,"updatedAt":"2026-11-18T12:00:00Z","nextStop":\#(stop("New", endsAt: quoted("2026-11-18T13:00:00Z"))),"stops":[\#(stop("New", endsAt: quoted("2026-11-18T13:00:00Z")))],"upcomingStops":[\#(carStop("NewCar", endsAt: quoted("2026-11-18T13:00:00Z")))]}"#

    let merged = SiriSnapshotChannel.merge(stored: storedWithKeys, update: update)

    XCTAssertNotNil(merged)
    let result = try decode(merged!)
    XCTAssertEqual(result.updatedAt, "2026-11-18T12:00:00Z")
    XCTAssertEqual(result.nextStop?.title, "New")
    XCTAssertEqual(result.stops.map { $0.title }, ["New"])
    XCTAssertEqual(result.upcomingStops?.map { $0.title }, ["NewCar"])
    XCTAssertEqual(result.places.map { $0.name }, ["Home"])
    XCTAssertEqual(result.carPlaces?.map { $0.name }, ["Clinic"])
    XCTAssertEqual(result.mapsApp, "googleMaps")
    XCTAssertTrue(result.announce)
  }

  func testB12R7_mergeIgnoresNoStoreBadStoreAndBadUpdate() throws {
    let update = #"{"version":1,"updatedAt":"2026-11-18T12:00:00Z","nextStop":null,"stops":[],"upcomingStops":[]}"#
    let stored = snapshotJSON()

    // No stored snapshot: the update is ignored.
    XCTAssertNil(SiriSnapshotChannel.merge(stored: nil, update: update))

    // Unreadable stored text, or another version: ignored.
    XCTAssertNil(SiriSnapshotChannel.merge(stored: "not json at all", update: update))
    let version2 = stored.replacingOccurrences(of: #""version":1"#, with: #""version":2"#)
    XCTAssertNil(SiriSnapshotChannel.merge(stored: version2, update: update))

    // An update that is not a JSON object: ignored, whatever the store holds.
    XCTAssertNil(SiriSnapshotChannel.merge(stored: stored, update: "[1]"))
    XCTAssertNil(SiriSnapshotChannel.merge(stored: stored, update: "nope"))
  }
}
