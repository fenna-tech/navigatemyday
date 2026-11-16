import CoreLocation
import Flutter
import MapKit
import UIKit

/// Route-time source for live ETA: a thin method channel (`nmd/eta`). The Dart side is
/// `lib/data/eta/mapkit_route_time_source.dart`; keep the two in step.
///
/// `estimate` takes `{fromLat, fromLng, toLat, toLng, mode}` (`mode` is the Dart `TravelMode`
/// enum name: `driving`, `walking`, `transit`, `cycling`) and returns the travel time in whole
/// minutes (rounded up), or nil. Any MapKit failure (no route, `loadingThrottled`, network,
/// the 10 s timeout) is a nil result, never a `FlutterError`. Malformed arguments are
/// `FlutterError(code: "bad_args")`; the Dart side maps that to null as well.
///
/// Driving sets `departureDate = now`, which makes MapKit's ETA traffic-aware.
final class EtaChannel {
  static let channelName = "nmd/eta"
  static let timeoutSeconds: TimeInterval = 10

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "estimate":
        guard
          let args = call.arguments as? [String: Any],
          let fromLat = (args["fromLat"] as? NSNumber)?.doubleValue,
          let fromLng = (args["fromLng"] as? NSNumber)?.doubleValue,
          let toLat = (args["toLat"] as? NSNumber)?.doubleValue,
          let toLng = (args["toLng"] as? NSNumber)?.doubleValue,
          let mode = args["mode"] as? String,
          ["driving", "walking", "transit", "cycling"].contains(mode)
        else {
          result(FlutterError(code: "bad_args", message: "estimate needs fromLat, fromLng, toLat, toLng and a known mode", details: nil))
          return
        }
        let from = CLLocationCoordinate2D(latitude: fromLat, longitude: fromLng)
        let to = CLLocationCoordinate2D(latitude: toLat, longitude: toLng)
        // MapKit requires the main thread; the Flutter handler already runs there, but be explicit.
        DispatchQueue.main.async {
          estimate(from: from, to: to, mode: mode) { minutes in result(minutes) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// One `MKDirections` per call. `completion` runs exactly once, on the main thread.
  private static func estimate(
    from: CLLocationCoordinate2D,
    to: CLLocationCoordinate2D,
    mode: String,
    completion: @escaping (Int?) -> Void
  ) {
    guard CLLocationCoordinate2DIsValid(from), CLLocationCoordinate2DIsValid(to),
      let transport = transportType(for: mode)
    else {
      completion(nil)
      return
    }

    let request = MKDirections.Request()
    request.source = mapItem(from)
    request.destination = mapItem(to)
    request.transportType = transport
    if mode == "driving" {
      request.departureDate = Date()
    }

    let directions = MKDirections(request: request)
    let once = OneShot(completion)

    directions.calculateETA { response, _ in
      let seconds = response?.expectedTravelTime
      DispatchQueue.main.async {
        guard let seconds, seconds.isFinite, seconds >= 0 else {
          once.finish(nil)
          return
        }
        once.finish(Int(ceil(seconds / 60)))
      }
    }

    DispatchQueue.main.asyncAfter(deadline: .now() + timeoutSeconds) {
      if once.finish(nil) {
        directions.cancel()
      }
    }
  }

  private static func transportType(for mode: String) -> MKDirectionsTransportType? {
    switch mode {
    case "driving": return .automobile
    case "walking": return .walking
    case "transit": return .transit
    case "cycling": return .cycling  // iOS 14+, below the app's deployment target
    default: return nil
    }
  }

  private static func mapItem(_ c: CLLocationCoordinate2D) -> MKMapItem {
    if #available(iOS 26.0, *) {
      return MKMapItem(location: CLLocation(latitude: c.latitude, longitude: c.longitude), address: nil)
    }
    return MKMapItem(placemark: MKPlacemark(coordinate: c))
  }
}

/// Delivers a result at most once (the timeout and the MapKit callback race). Main thread only.
private final class OneShot {
  private var completion: ((Int?) -> Void)?

  init(_ completion: @escaping (Int?) -> Void) {
    self.completion = completion
  }

  /// Returns true if this call delivered the result.
  @discardableResult
  func finish(_ minutes: Int?) -> Bool {
    guard let completion else { return false }
    self.completion = nil
    completion(minutes)
    return true
  }
}
