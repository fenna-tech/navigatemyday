import AVFoundation
import Foundation
import os

/// Speaks the destination sentence (built by Dart, M12) before CarPlay hands off to the maps app.
/// Mirrors the phone's behavior: speak, then continue; continue anyway when speech finishes, is
/// cancelled, or has not finished after `timeoutSeconds`. `then` runs exactly once.
@MainActor
final class CarPlayAnnouncer: NSObject, AVSpeechSynthesizerDelegate {
  /// Longest wait for speech before continuing (same 8 s as the phone).
  static let timeoutSeconds: UInt64 = 8

  private let synthesizer = AVSpeechSynthesizer()
  private var pending: (() -> Void)?
  private var timeoutTask: Task<Void, Never>?
  private var currentUtterance: AVSpeechUtterance?
  private var token: UInt = 0
  private static let log = Logger(subsystem: "tech.fenna.navigatemyday", category: "CarPlayAnnouncer")

  /// True from `announce` until `then` has run (or `cancel`). Callers ignore taps meanwhile.
  private(set) var isAnnouncing = false

  override init() {
    super.init()
    synthesizer.delegate = self
  }

  /// Speaks `text`, then runs `then` once. Ignored while another announcement is in progress.
  /// Blank text runs `then` immediately.
  func announce(_ text: String, then: @escaping () -> Void) {
    guard !isAnnouncing else { return }
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else {
      then()
      return
    }
    isAnnouncing = true
    pending = then
    token &+= 1
    let myToken = token

    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(
        .playback, mode: .voicePrompt,
        options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
      try session.setActive(true)
    } catch {
      // Speak anyway; the timeout below still guarantees the hand-off.
      Self.log.debug("Audio session setup failed: \(String(describing: type(of: error)), privacy: .public)")
    }

    let utterance = AVSpeechUtterance(string: trimmed)
    currentUtterance = utterance
    synthesizer.speak(utterance)
    timeoutTask = Task { [weak self] in
      try? await Task.sleep(nanoseconds: Self.timeoutSeconds * 1_000_000_000)
      guard !Task.isCancelled else { return }
      guard let self, self.token == myToken, self.isAnnouncing else { return }
      self.synthesizer.stopSpeaking(at: .immediate)
      self.finish(runThen: true)
    }
  }

  /// Stops speaking without running `then` (the scene went away).
  func cancel() {
    guard isAnnouncing else { return }
    synthesizer.stopSpeaking(at: .immediate)
    finish(runThen: false)
  }

  private func finish(runThen: Bool) {
    guard isAnnouncing else { return }
    isAnnouncing = false
    currentUtterance = nil
    timeoutTask?.cancel()
    timeoutTask = nil
    let then = pending
    pending = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    if runThen { then?() }
  }

  nonisolated func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance
  ) {
    Task { @MainActor in
      guard utterance === self.currentUtterance else { return }
      self.finish(runThen: true)
    }
  }

  nonisolated func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance
  ) {
    Task { @MainActor in
      guard utterance === self.currentUtterance else { return }
      self.finish(runThen: true)
    }
  }
}
