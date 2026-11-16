import CarPlay
import UIKit

/// CarPlay Driving Task scene: one `CPListTemplate` built from the Siri snapshot
/// (`SiriSnapshotReader`). Tapping a row hands the ready-made `carUrl` to the maps app.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
  private var interfaceController: CPInterfaceController?
  private weak var scene: CPTemplateApplicationScene?
  private var observer: NSObjectProtocol?
  private let list = CPListTemplate(title: "NavigateMyDay", sections: [])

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
    self.interfaceController = nil
    scene = nil
  }

  private func updateSections() {
    let snapshot = SiriSnapshotReader.load()
    let stops = snapshot?.upcomingStops ?? []
    let places = snapshot?.carPlaces ?? []
    var itemRoom = CPListTemplate.maximumItemCount
    var sections: [CPListSection] = []

    let stopItems = stops.prefix(max(0, itemRoom)).map { stop -> CPListItem in
      // M13: append the ETA to detailText here.
      let joined = [stop.timeLabel, stop.address].compactMap { $0 }.filter { !$0.isEmpty }
        .joined(separator: " · ")
      let detail: String? = joined.isEmpty ? nil : joined
      return makeItem(text: stop.title, detail: detail, url: stop.carUrl, fallback: stop.carFallbackUrl)
    }
    if !stopItems.isEmpty {
      sections.append(CPListSection(items: stopItems, header: String(localized: "Upcoming"), sectionIndexTitle: nil))
      itemRoom -= stopItems.count
    }

    let placeItems = places.prefix(max(0, itemRoom)).map { place in
      makeItem(text: place.name, detail: place.address, url: place.carUrl, fallback: place.carFallbackUrl)
    }
    if !placeItems.isEmpty {
      sections.append(CPListSection(items: placeItems, header: String(localized: "Places"), sectionIndexTitle: nil))
    }

    list.updateSections(Array(sections.prefix(CPListTemplate.maximumSectionCount)))
  }

  private func makeItem(text: String, detail: String?, url: String, fallback: String?) -> CPListItem {
    let item = CPListItem(text: text, detailText: detail)
    item.accessoryType = .disclosureIndicator
    item.handler = { [weak self] _, completion in
      self?.open(url: url, fallback: fallback)
      completion()
    }
    return item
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
