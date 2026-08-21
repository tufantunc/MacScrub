import Foundation
import Observation
import CoreGraphics
import AudioToolbox

@MainActor
@Observable
final class CleaningModeManager {
    private(set) var isActive = false
    private(set) var idleExitDeadline: Date = .distantPast
    private(set) var modifierDetector: ModifierKeyDetector
    let settings: SettingsStore
    private var eventBlocker: EventBlockerProtocol
    private let lidMonitor: LidMonitorProtocol
    private var timeoutTask: Task<Void, Never>?
    private let exitSoundID: SystemSoundID = 1057

    weak var overlayController: OverlayWindowController?

    init(settings: SettingsStore, eventBlocker: EventBlockerProtocol, lidMonitor: LidMonitorProtocol) {
        self.settings = settings
        self.eventBlocker = eventBlocker
        self.lidMonitor = lidMonitor
        // Minimal placeholder so the non-optional property is set before
        // makeDetector() (an instance method) can be called.
        self.modifierDetector = ModifierKeyDetector(requiredKeys: [])
        self.modifierDetector = makeDetector()

        self.lidMonitor.onLidOpen = { [weak self] in
            guard let self else { return }
            if self.settings.exitOnLidOpen {
                self.deactivate()
            }
        }
    }

    private func makeDetector() -> ModifierKeyDetector {
        let detector = ModifierKeyDetector(
            requiredKeys: settings.exitKeyModifiers,
            holdDuration: 3.0
        )
        detector.onAllKeysHeld = { [weak self] in
            self?.deactivate()
        }
        return detector
    }

    func activate() {
        guard !isActive else { return }

        modifierDetector = makeDetector()

        eventBlocker.onFlagsChanged = { [weak self] flags in
            self?.modifierDetector.updateFlags(flags)
        }
        eventBlocker.onKeyActivity = { [weak self] in
            self?.noteActivity()
        }

        let success = eventBlocker.start()
        guard success else {
            eventBlocker.stop()
            return
        }

        isActive = true
        // Deliberately not guarded like eventBlocker above: lid monitoring is best-effort.
        // If it cannot start, cleaning mode is still fully usable — only "exit on lid open"
        // won't fire — so aborting would be the worse outcome.
        lidMonitor.start()
        overlayController?.show(manager: self)
        startIdleTimeout()
    }

    func deactivate() {
        guard isActive else { return }
        eventBlocker.stop()
        lidMonitor.stop()
        modifierDetector.reset()
        timeoutTask?.cancel()
        timeoutTask = nil
        isActive = false
        overlayController?.hide()
        AudioServicesPlaySystemSound(exitSoundID)
    }

    func noteActivity() {
        guard isActive else { return }
        idleExitDeadline = .now + TimeInterval(settings.timeoutDuration)
    }

    private func startIdleTimeout() {
        timeoutTask?.cancel()
        idleExitDeadline = .now + TimeInterval(settings.timeoutDuration)
        timeoutTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                let remaining = self.idleExitDeadline.timeIntervalSinceNow
                if remaining <= 0 {
                    self.deactivate()
                    return
                }
                try? await Task.sleep(for: .seconds(remaining))
            }
        }
    }
}
