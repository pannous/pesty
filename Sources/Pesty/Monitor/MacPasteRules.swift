import Foundation

/// Decides what MacPaste does, free of AppKit so it can be tested without
/// real clicks or key presses.
struct MacPasteRules {
    /// The dictation bar may close just before the clipboard changes.
    private static let dictationBarGrace: TimeInterval = 1
    /// No paste of our own if a Command-V arrives within this time anyway.
    private static let dictationPasteDelay: TimeInterval = 0.3
    /// A clipboard change this soon after Command-C or Command-X is that copy, not a dictation.
    private static let ownCopyWindow: TimeInterval = 0.5

    enum Input {
        case mouseDragged
        case mouseUp(clickCount: Int)
        case copyKey
        case pasteKey
        case dictationBarSeen
        case clipboardChanged
        case tick
    }

    enum Action {
        case copy
        case paste
    }

    var isPaused = false {
        didSet {
            isDragging = false
            pasteDueSince = nil
        }
    }

    private var isDragging = false
    private var dictationBarLastSeen = -TimeInterval.infinity
    private var lastCopyKey = -TimeInterval.infinity
    private var pasteDueSince: TimeInterval?

    mutating func handle(_ input: Input, at time: TimeInterval) -> Action? {
        guard !isPaused else { return nil }
        switch input {
        case .mouseDragged:
            isDragging = true
        case .mouseUp(let clickCount):
            defer { isDragging = false }
            if isDragging || clickCount >= 2 { return .copy }
        case .copyKey:
            lastCopyKey = time
        case .pasteKey:
            pasteDueSince = nil
        case .dictationBarSeen:
            dictationBarLastSeen = time
        case .clipboardChanged:
            if time - dictationBarLastSeen <= Self.dictationBarGrace, time - lastCopyKey > Self.ownCopyWindow {
                pasteDueSince = time
            }
        case .tick:
            if let since = pasteDueSince, time - since >= Self.dictationPasteDelay {
                pasteDueSince = nil
                return .paste
            }
        }
        return nil
    }
}
