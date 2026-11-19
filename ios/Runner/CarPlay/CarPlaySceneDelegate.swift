import CarPlay
import UIKit

/// CarPlay Driving Task scene: one `CPListTemplate` built from the Siri snapshot
/// (`SiriSnapshotReader`). Tapping a row hands the ready-made `carUrl` to the maps app.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
  private var interfaceController: CPInterfaceController?
  private weak var scene: CPTemplateApplicationScene?
  private var observer: NSObjectProtocol?
  /// Fires at the earliest future `endsAt` of the listed stops so an ended row drops off with no
  /// new snapshot (B12). One timer, replaced on every refresh.
  private var endTimer: Timer?
  private let list = CPListTemplate(title: "NavigateMyDay", sections: [])
  /// Speaks the destination before the hand-off when Announce destination is on (M12).
  private let announcer = CarPlayAnnouncer()

  func templateApplicationScene(
    _ templateApplicationScene: CPTemplateApplicationScene,
    didConnect interfaceController: CPInterfaceController
  ) {
    scene = templateApplicationScene
    self.interfaceController = interfaceController
    list.emptyViewTitleVariants = [String(localized: "No upcoming stops or places")]
    list.emptyViewSubtitleVariants = [String(localized: "Open NavigateMyDay on your iPhone")]
    updateSections()
    interfaceController.setRootTemplate(list, animated: false, completion: nil)
    if let observer { NotificationCenter.default.removeObserver(observer) }
    observer = NotificationCenter.default.addObserver(
      forName: .nmdSiriSnapshotDidChange, object: nil, queue: .main
    ) { [weak self] _ in self?.updateSections() }
  }

  func templateApplicationScene(
    _ templateApplicationScene: CPTemplateApplicationScene,
    didDisconnectInterfaceController interfaceController: CPInterfaceController
  ) {
    if let observer { NotificationCenter.default.removeObserver(observer) }
    observer = nil
    endTimer?.invalidate()
    endTimer = nil
    announcer.cancel()
    self.interfaceController = nil
    scene = nil
  }

  private func updateSections() {
    let snapshot = SiriSnapshotReader.load()
    let now = Date()
    let stops = snapshot?.currentCarStops(now: now) ?? []
    scheduleRefresh(after: stops.compactMap { $0.endsAt }.filter { $0 > now }.min(), now: now)
    let places = snapshot?.carPlaces ?? []
    var itemRoom = CPListTemplate.maximumItemCount
    var sections: [CPListSection] = []

    let stopItems = stops.prefix(max(0, itemRoom)).map { stop -> CPListItem in
      // M13: append the ETA to detailText here.
      let joined = [stop.timeLabel, stop.address].compactMap { $0 }.filter { !$0.isEmpty }
        .joined(separator: " · ")
      let detail: String? = joined.isEmpty ? nil : joined
      return makeItem(
        text: stop.title, detail: detail, url: stop.carUrl, fallback: stop.carFallbackUrl,
        speech: snapshot?.spokenAnnouncement(stop.announcement))
    }
    if !stopItems.isEmpty {
      sections.append(CPListSection(items: stopItems, header: String(localized: "Upcoming"), sectionIndexTitle: nil))
      itemRoom -= stopItems.count
    }

    let placeItems = places.prefix(max(0, itemRoom)).map { place in
      makeItem(
        text: place.name, detail: place.address, url: place.carUrl, fallback: place.carFallbackUrl,
        speech: snapshot?.spokenAnnouncement(place.announcement))
    }
    if !placeItems.isEmpty {
      sections.append(CPListSection(items: placeItems, header: String(localized: "Places"), sectionIndexTitle: nil))
    }

    list.updateSections(Array(sections.prefix(CPListTemplate.maximumSectionCount)))
  }

  private func scheduleRefresh(after fireDate: Date?, now: Date) {
    endTimer?.invalidate()
    endTimer = nil
    guard let fireDate else { return }
    endTimer = Timer.scheduledTimer(withTimeInterval: fireDate.timeIntervalSince(now), repeats: false) {
      [weak self] _ in self?.updateSections()
    }
  }

  /// `speech` is the sentence to speak before opening Maps; nil (Announce destination off, or no
  /// sentence) opens immediately.
  private func makeItem(
    text: String, detail: String?, url: String, fallback: String?, speech: String?
  ) -> CPListItem {
    let item = CPListItem(text: text, detailText: detail)
    item.accessoryType = .disclosureIndicator
    item.handler = { [weak self] _, completion in
      self?.handleTap(url: url, fallback: fallback, speech: speech)
      completion()
    }
    return item
  }

  private func handleTap(url: String, fallback: String?, speech: String?) {
    // Single flight, like the phone: taps while speaking are ignored.
    guard !announcer.isAnnouncing else { return }
    guard let speech else {
      open(url: url, fallback: fallback)
      return
    }
    announcer.announce(speech) { [weak self] in
      self?.open(url: url, fallback: fallback)
    }
  }

  private func open(url: String, fallback: String?) {
    open(candidates: [url, fallback].compactMap { $0 })
  }

  private func open(candidates: [String]) {
    var remaining = candidates
    while !remaining.isEmpty {
      let candidate = remaining.removeFirst()
      guard let target = URL(string: candidate), canOpen(target) else { continue }
      let rest = remaining
      scene?.open(target, options: nil, completionHandler: { [weak self] success in
        guard !success else { return }
        DispatchQueue.main.async { self?.open(candidates: rest) }
      })
      return
    }
    DispatchQueue.main.async { [weak self] in self?.showCouldNotOpen() }
  }

  private func canOpen(_ url: URL) -> Bool {
    if url.scheme?.lowercased() == "https" { return true }
    return UIApplication.shared.canOpenURL(url)
  }

  private func showCouldNotOpen() {
    guard interfaceController?.presentedTemplate == nil else { return }
    let ok = CPAlertAction(title: String(localized: "OK"), style: .default) { [weak self] _ in
      self?.interfaceController?.dismissTemplate(animated: true, completion: nil)
    }
    let alert = CPAlertTemplate(titleVariants: [String(localized: "Couldn't open Maps")], actions: [ok])
    interfaceController?.presentTemplate(alert, animated: true, completion: nil)
  }
}
