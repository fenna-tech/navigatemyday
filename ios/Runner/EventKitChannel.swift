import EventKit
import CoreLocation
import Flutter
import UIKit

/// Apple Calendar for Flutter: a thin, project-owned method channel over
/// EventKit (`nmd/eventkit`). The Dart side is
/// `lib/data/calendars/apple/eventkit_channel.dart`; keep the two in step.
///
/// Wire format: arguments and results are plain maps. Timed instants are
/// milliseconds since the epoch (UTC). All-day dates are local calendar
/// components (`y`/`m`/`d`); the end components are the LAST day (inclusive),
/// because that is how EventKit stores an all-day end (23:59:59 of the last
/// day). The Dart side converts to the exclusive end.
///
/// Errors are `FlutterError` with code `denied`, `notFound`, `readOnly`,
/// `badRequest` or `failed`. Event notes are never read or written.
final class EventKitChannel {
  static let channelName = "nmd/eventkit"

  private let store = EKEventStore()
  /// One serial queue for every store call: EKEventStore is not documented as
  /// thread-safe, and the calls can block.
  private let queue = DispatchQueue(label: "tech.fenna.navigatemyday.eventkit", qos: .userInitiated)

  private struct ChannelError: Error {
    let code: String
    let message: String
  }

  static func register(with messenger: FlutterBinaryMessenger) {
    let instance = EventKitChannel()
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      instance.handle(call, result: result)
    }
  }

  // MARK: Dispatch

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "authorizationStatus":
      respond(result) { self.statusName() }
    case "requestFullAccess":
      requestFullAccess(result)
    case "calendars":
      respond(result) { try self.calendars() }
    case "events":
      respond(result) { try self.events(args) }
    case "save":
      respond(result) { try self.save(args) }
    case "delete":
      respond(result) { try self.delete(args) }
    case "defaultCalendarId":
      respond(result) { try self.defaultCalendarId() }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Runs [work] on the store queue and answers on the main thread.
  private func respond(_ result: @escaping FlutterResult, _ work: @escaping () throws -> Any?) {
    queue.async {
      let outcome: Result<Any?, Error> = Result { try work() }
      DispatchQueue.main.async {
        switch outcome {
        case .success(let value):
          result(value)
        case .failure(let error):
          if let e = error as? ChannelError {
            result(FlutterError(code: e.code, message: e.message, details: nil))
          } else {
            result(FlutterError(code: "failed", message: (error as NSError).localizedDescription, details: nil))
          }
        }
      }
    }
  }

  // MARK: Authorization

  private func statusName() -> String {
    let status = EKEventStore.authorizationStatus(for: .event)
    if #available(iOS 17.0, *) {
      switch status {
      case .notDetermined: return "notDetermined"
      case .restricted: return "restricted"
      case .fullAccess: return "fullAccess"
      case .writeOnly: return "writeOnly"
      default: return "denied"
      }
    }
    // iOS 16: "authorized" is full read/write access.
    switch status {
    case .notDetermined: return "notDetermined"
    case .restricted: return "restricted"
    case .authorized: return "fullAccess"
    default: return "denied"
    }
  }

  /// iOS 17+ asks for full access; iOS 16 uses the single event permission.
  /// Answers with the resulting status; a refusal is `denied`, not an error.
  private func requestFullAccess(_ result: @escaping FlutterResult) {
    let finish: (Bool, Error?) -> Void = { [weak self] _, _ in
      guard let self = self else { return }
      DispatchQueue.main.async { result(self.statusName()) }
    }
    if #available(iOS 17.0, *) {
      store.requestFullAccessToEvents(completion: finish)
    } else {
      store.requestAccess(to: .event, completion: finish)
    }
  }

  private func requireFullAccess() throws {
    if statusName() != "fullAccess" {
      throw ChannelError(code: "denied", message: "Calendar access is not granted")
    }
  }

  // MARK: Calendars

  private func calendars() throws -> [[String: Any]] {
    try requireFullAccess()
    return store.calendars(for: .event).map { calendar in
      [
        "id": calendar.calendarIdentifier,
        "title": calendar.title,
        "accountLabel": calendar.source?.title ?? "",
        "allowsContentModifications": calendar.allowsContentModifications,
        "colorValue": argb(calendar.cgColor),
      ]
    }
  }

  private func defaultCalendarId() throws -> String? {
    try requireFullAccess()
    return store.defaultCalendarForNewEvents?.calendarIdentifier
  }

  private func argb(_ color: CGColor?) -> Int {
    guard let color = color else { return 0xFF6A6F63 }
    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    guard UIColor(cgColor: color).getRed(&r, green: &g, blue: &b, alpha: &a) else {
      return 0xFF6A6F63
    }
    func byte(_ v: CGFloat) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
    return (byte(a) << 24) | (byte(r) << 16) | (byte(g) << 8) | byte(b)
  }

  // MARK: Events

  private func events(_ args: [String: Any]) throws -> [[String: Any]] {
    try requireFullAccess()
    guard let ids = args["calendarIds"] as? [String],
      let startMs = args["startMs"] as? NSNumber,
      let endMs = args["endMs"] as? NSNumber
    else {
      throw ChannelError(code: "badRequest", message: "events needs calendarIds, startMs, endMs")
    }
    // An empty or unresolvable list must mean "nothing", not "every calendar"
    // (a nil calendars array in the predicate means all of them).
    let calendars = ids.compactMap { store.calendar(withIdentifier: $0) }
    if calendars.isEmpty { return [] }
    store.refreshSourcesIfNecessary()
    let predicate = store.predicateForEvents(
      withStart: date(ms: startMs.int64Value),
      end: date(ms: endMs.int64Value),
      calendars: calendars)
    return store.events(matching: predicate).compactMap { eventMap($0) }
  }

  private func date(ms: Int64) -> Date {
    Date(timeIntervalSince1970: TimeInterval(ms) / 1000.0)
  }

  private func ms(_ date: Date) -> Int64 {
    Int64((date.timeIntervalSince1970 * 1000.0).rounded())
  }

  /// The location the user sees: the structured title first, then the plain
  /// text (the same order the Swift reference used).
  private func displayLocation(_ event: EKEvent) -> String? {
    for candidate in [event.structuredLocation?.title, event.location] {
      if let value = candidate, !value.isEmpty { return value }
    }
    return nil
  }

  private func eventMap(_ event: EKEvent) -> [String: Any]? {
    guard let identifier = event.eventIdentifier, let start = event.startDate,
      let end = event.endDate
    else { return nil }
    var map: [String: Any] = [
      "eventIdentifier": identifier,
      "calendarId": event.calendar.calendarIdentifier,
      "title": event.title ?? "",
      "isAllDay": event.isAllDay,
      "isRecurring": event.hasRecurrenceRules || event.isDetached,
      "occurrenceStartMs": ms(start),
    ]
    if let location = displayLocation(event) { map["location"] = location }
    // Coordinates of a Maps-picked place, so Dart can estimate the ETA without
    // geocoding the title. Skipped when invalid or the (0, 0) "unset" value.
    if let c = event.structuredLocation?.geoLocation?.coordinate,
      CLLocationCoordinate2DIsValid(c), !(c.latitude == 0 && c.longitude == 0)
    {
      map["latitude"] = c.latitude
      map["longitude"] = c.longitude
    }
    if event.isAllDay {
      // EventKit stores the last day inclusive (end 23:59:59 of that day, or
      // midnight of it for some sources), so send the end's DAY and let Dart
      // add the day that makes it exclusive. An end before the start is
      // clamped to the start day.
      var cal = Calendar(identifier: .gregorian)
      cal.timeZone = event.timeZone ?? TimeZone.current
      let s = cal.dateComponents([.year, .month, .day], from: start)
      let e = cal.dateComponents([.year, .month, .day], from: end < start ? start : end)
      map["startY"] = s.year
      map["startM"] = s.month
      map["startD"] = s.day
      map["endY"] = e.year
      map["endM"] = e.month
      map["endD"] = e.day
    } else {
      map["startMs"] = ms(start)
      map["endMs"] = ms(end)
    }
    return map
  }

  // MARK: Lookup

  /// One occurrence: `store.event(withIdentifier:)` only returns the first
  /// occurrence of a series, so a recurring occurrence is found by a narrow
  /// predicate around its start and matched on identifier and start.
  private func findEvent(identifier: String, occurrenceMs: Int64?) -> EKEvent? {
    guard let occurrenceMs = occurrenceMs else {
      return store.event(withIdentifier: identifier)
    }
    let at = date(ms: occurrenceMs)
    let predicate = store.predicateForEvents(
      withStart: at.addingTimeInterval(-60),
      end: at.addingTimeInterval(60),
      calendars: nil)
    return store.events(matching: predicate).first { candidate in
      candidate.eventIdentifier == identifier
        && abs(candidate.startDate.timeIntervalSince(at)) < 1.0
    }
  }

  // MARK: Write

  private func save(_ args: [String: Any]) throws -> [String: Any] {
    try requireFullAccess()
    guard let calendarId = args["calendarId"] as? String,
      let title = args["title"] as? String,
      let isAllDay = args["isAllDay"] as? Bool
    else {
      throw ChannelError(code: "badRequest", message: "save needs calendarId, title, isAllDay")
    }
    guard let calendar = store.calendar(withIdentifier: calendarId) else {
      throw ChannelError(code: "notFound", message: "Calendar not found")
    }
    guard calendar.allowsContentModifications else {
      throw ChannelError(code: "readOnly", message: "Calendar is read-only")
    }

    let event: EKEvent
    if let identifier = args["eventIdentifier"] as? String {
      let occurrence = (args["occurrenceStartMs"] as? NSNumber)?.int64Value
      guard let found = findEvent(identifier: identifier, occurrenceMs: occurrence) else {
        throw ChannelError(code: "notFound", message: "Event not found")
      }
      // Events are never moved between calendars.
      guard found.calendar.calendarIdentifier == calendarId else {
        throw ChannelError(code: "badRequest", message: "Moving an event to another calendar is not supported")
      }
      event = found
    } else {
      event = EKEvent(eventStore: store)
      event.calendar = calendar
    }

    event.title = title
    event.isAllDay = isAllDay
    if isAllDay {
      var cal = Calendar(identifier: .gregorian)
      cal.timeZone = event.timeZone ?? TimeZone.current
      guard let start = components(args, prefix: "start", calendar: cal),
        let lastDay = components(args, prefix: "end", calendar: cal)
      else {
        throw ChannelError(code: "badRequest", message: "All-day save needs startY/M/D and endY/M/D")
      }
      event.startDate = start
      // 23:59:59 of the last day, as Calendar.app stores it.
      event.endDate = cal.date(byAdding: DateComponents(day: 1, second: -1), to: lastDay) ?? lastDay
    } else {
      guard let startMs = args["startMs"] as? NSNumber, let endMs = args["endMs"] as? NSNumber else {
        throw ChannelError(code: "badRequest", message: "Timed save needs startMs and endMs")
      }
      event.startDate = date(ms: startMs.int64Value)
      event.endDate = date(ms: endMs.int64Value)
    }

    // Leave a structured location (with coordinates) alone unless the user
    // changed the text; then replace it with the plain text.
    let newLocation = (args["location"] as? String).flatMap { $0.isEmpty ? nil : $0 }
    if newLocation != displayLocation(event) {
      event.structuredLocation = nil
      event.location = newLocation
    }
    // Notes are never touched.

    do {
      try store.save(event, span: .thisEvent, commit: true)
    } catch {
      throw ChannelError(code: "failed", message: (error as NSError).localizedDescription)
    }
    guard let saved = eventMap(event) else {
      throw ChannelError(code: "failed", message: "Saved event has no identifier")
    }
    return saved
  }

  private func components(_ args: [String: Any], prefix: String, calendar: Calendar) -> Date? {
    guard let y = args["\(prefix)Y"] as? Int, let m = args["\(prefix)M"] as? Int,
      let d = args["\(prefix)D"] as? Int
    else { return nil }
    return calendar.date(from: DateComponents(year: y, month: m, day: d))
  }

  private func delete(_ args: [String: Any]) throws -> Any? {
    try requireFullAccess()
    guard let identifier = args["eventIdentifier"] as? String else {
      throw ChannelError(code: "badRequest", message: "delete needs eventIdentifier")
    }
    let occurrence = (args["occurrenceStartMs"] as? NSNumber)?.int64Value
    guard let event = findEvent(identifier: identifier, occurrenceMs: occurrence) else {
      throw ChannelError(code: "notFound", message: "Event not found")
    }
    guard event.calendar.allowsContentModifications else {
      throw ChannelError(code: "readOnly", message: "Calendar is read-only")
    }
    do {
      try store.remove(event, span: .thisEvent, commit: true)
    } catch {
      throw ChannelError(code: "failed", message: (error as NSError).localizedDescription)
    }
    return nil
  }
}
