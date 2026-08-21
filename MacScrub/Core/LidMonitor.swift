import Foundation
import IOKit
import IOKit.pwr_mgt

private let kIOMessageSystemWillPowerOn: UInt32 = 0x04000320

// Watches system wake, not lid position — IOKit exposes no lid-open notification. So
// "exit on lid open" fires on any wake, and not on a clamshell open that caused no sleep
// (e.g. with an external display attached).
@MainActor
protocol LidMonitorProtocol: AnyObject {
    var onLidOpen: (() -> Void)? { get set }
    /// Mirrors EventBlockerProtocol: false means acquisition failed and nothing is held.
    @discardableResult func start() -> Bool
    func stop()
}

@MainActor
final class LidMonitor: LidMonitorProtocol {
    var onLidOpen: (() -> Void)?
    private var rootPort: io_object_t = 0
    private var notificationPort: IONotificationPortRef?
    private var notifier: io_object_t = 0

    // start() is all-or-nothing: every failure path calls stop(), so the three IOKit handles
    // are held together or not at all — which is what makes notificationPort a valid "not
    // running" test even though rootPort is acquired first. (EventBlocker instead commits to
    // its properties only on success; its CF handles self-release, these must be released
    // explicitly, so the same goal needs the opposite idiom.)
    @discardableResult
    func start() -> Bool {
        guard notificationPort == nil else { return true }
        rootPort = IORegistryEntryFromPath(kIOMainPortDefault, "IOService:/")
        guard rootPort != 0 else { return false }

        notificationPort = IONotificationPortCreate(kIOMainPortDefault)
        guard let notificationPort else {
            stop()  // releases rootPort
            return false
        }

        let runLoopSource = IONotificationPortGetRunLoopSource(notificationPort).takeUnretainedValue()
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .defaultMode)

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let result = IOServiceAddInterestNotification(
            notificationPort,
            rootPort,
            kIOGeneralInterest,
            lidCallback,
            selfPtr,
            &notifier
        )
        guard result == KERN_SUCCESS else {
            // notifier stays 0 while notificationPort does not, so without unwinding the
            // re-entry guard would refuse every future start() with the source still installed.
            stop()
            return false
        }
        return true
    }

    func stop() {
        if notifier != 0 {
            IOObjectRelease(notifier)
            notifier = 0
        }
        if let notificationPort {
            let runLoopSource = IONotificationPortGetRunLoopSource(notificationPort).takeUnretainedValue()
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .defaultMode)
            IONotificationPortDestroy(notificationPort)
            self.notificationPort = nil
        }
        if rootPort != 0 {
            IOObjectRelease(rootPort)
            rootPort = 0
        }
    }
}

private func lidCallback(
    refcon: UnsafeMutableRawPointer?,
    service: UInt32,
    messageType: UInt32,
    messageArgument: UnsafeMutableRawPointer?
) {
    guard messageType == kIOMessageSystemWillPowerOn else { return }
    guard let refcon else { return }
    let monitor = Unmanaged<LidMonitor>.fromOpaque(refcon).takeUnretainedValue()
    Task { @MainActor in
        monitor.onLidOpen?()
    }
}
