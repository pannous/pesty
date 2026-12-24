#if !MAS
import AppKit
import Carbon.HIToolbox

/// X11-style convenience: selecting text copies it, and a dictation that Claude
/// could only put on the clipboard is pasted. Global monitors never see events
/// in Pesty's own windows, so dragging cards stays untouched.
@MainActor
final class MacPasteService {
    static let shared = MacPasteService()

    private static let dictationAppName = "Claude"
    private static let dictationBarLayer = 25
    private static let pollInterval: TimeInterval = 0.1

    private var rules = MacPasteRules()
    private var timer: Timer?
    private var eventMonitor: Any?
    private var lastChangeCount = 0

    var isPaused = false {
        didSet { rules.isPaused = isPaused }
    }

    func setEnabled(_ enabled: Bool) {
        timer?.invalidate()
        timer = nil
        if let eventMonitor { NSEvent.removeMonitor(eventMonitor) }
        eventMonitor = nil
        guard enabled else { return }

        rules = MacPasteRules()
        rules.isPaused = isPaused
        lastChangeCount = NSPasteboard.general.changeCount
        PasteService.ensureAccessibility(prompt: true)
        let t = Timer(timeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    /// Key events only arrive if the monitor is added once Accessibility is granted.
    private func watchEventsWhenTrusted() {
        guard eventMonitor == nil, AXIsProcessTrusted() else { return }
        eventMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDragged, .leftMouseUp, .keyDown]
        ) { [weak self] event in
            MainActor.assumeIsolated { self?.observe(event) }
        }
    }

    private func observe(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDragged:
            feed(.mouseDragged)
        case .leftMouseUp:
            feed(.mouseUp(clickCount: event.clickCount))
        case .keyDown where event.modifierFlags.contains(.command):
            switch Int(event.keyCode) {
            case kVK_ANSI_C, kVK_ANSI_X: feed(.copyKey)
            case kVK_ANSI_V: feed(.pasteKey)
            default: break
            }
        default:
            break
        }
    }

    private func poll() {
        watchEventsWhenTrusted()
        if isDictationBarOnScreen() { feed(.dictationBarSeen) }
        let changeCount = NSPasteboard.general.changeCount
        if changeCount != lastChangeCount {
            lastChangeCount = changeCount
            feed(.clipboardChanged)
        }
        feed(.tick)
    }

    private func feed(_ input: MacPasteRules.Input) {
        switch rules.handle(input, at: ProcessInfo.processInfo.systemUptime) {
        case .copy:
            feed(.copyKey)
            PasteService.sendCommandKey(kVK_ANSI_C)
        case .paste:
            PasteService.sendCommandKey(kVK_ANSI_V)
        case nil:
            break
        }
    }

    private func isDictationBarOnScreen() -> Bool {
        let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains {
            $0[kCGWindowLayer as String] as? Int == Self.dictationBarLayer
                && $0[kCGWindowOwnerName as String] as? String == Self.dictationAppName
        }
    }
}
#endif
