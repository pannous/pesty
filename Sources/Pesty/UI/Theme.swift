import SwiftUI

enum Theme {
    static let cardWidth: CGFloat = 215
    static let cardSpacing: CGFloat = 22
    static let topBarHeight: CGFloat = 46
    static let cardStripTopPadding: CGFloat = 7
    static let cardStripBottomPadding: CGFloat = 10
    static let cornerRadius: CGFloat = 16
    static let cardCorner: CGFloat = 19
    static let headerHeight: CGFloat = 68
    static let fileIconSize: CGFloat = 64

    static let panelTint = Color.white.opacity(0.10)
    static let cardBody = adaptive(day: .init(white: 1, alpha: 0.94), night: .init(white: 0.15, alpha: 0.94))
    static let cardBorder = cardInk(day: 0.12, night: 0.14)
    static let checkerboardBase = adaptive(day: .init(white: 1, alpha: 1), night: .init(white: 0.22, alpha: 1))
    static let checkerboardSquare = adaptive(day: .init(white: 0.87, alpha: 1), night: .init(white: 0.30, alpha: 1))
    static let selection = Color(red: 0.0, green: 0.478, blue: 1.0)
    static let selectedCardRing: CGFloat = 6
    // Leave 43 pt beyond the selected-card ring at either strip edge while
    // preserving the ScrollView's normal clipping behavior.
    static let cardStripHorizontalPadding: CGFloat = selectedCardRing + 22

    static let chromeTextPrimary = Color.white.opacity(0.95)
    static let chromeTextSecondary = Color.white.opacity(0.55)
    static let chromeTextTertiary = Color.white.opacity(0.34)

    static let cardTextPrimary = cardInk(day: 0.82, night: 0.90)
    static let cardTextSecondary = cardInk(day: 0.52, night: 0.60)
    static let cardTextTertiary = cardInk(day: 0.34, night: 0.42)

    static let headerText = Color.white
    static let headerSubText = Color.white.opacity(0.78)

    static let fieldBG = Color.white.opacity(0.09)
    static let pillBG = Color.white.opacity(0.10)
    static let pillSelected = Color.white.opacity(0.18)

    /// Follows the system appearance, also while the bar is open.
    private static func adaptive(day: NSColor, night: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? night : day
        })
    }

    /// Black on day cards, white on night cards.
    private static func cardInk(day: CGFloat, night: CGFloat) -> Color {
        adaptive(day: .init(white: 0, alpha: day), night: .init(white: 1, alpha: night))
    }
}

extension Date {
    var clipRelative: String {
        let secs = -timeIntervalSinceNow
        switch secs {
        case ..<5:        return String(localized: "Now")
        case ..<60:       return String(localized: "\(Int(secs))s")
        case ..<3600:     return String(localized: "\(Int(secs / 60))m")
        case ..<86_400:   return String(localized: "\(Int(secs / 3600))h")
        case ..<604_800:  return String(localized: "\(Int(secs / 86_400))d")
        default:
            let f = DateFormatter()
            f.dateFormat = "MMM d"
            return f.string(from: self)
        }
    }

    var clipRelativeLong: String {
        let secs = -timeIntervalSinceNow
        if secs < 8 { return String(localized: "Just now") }
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .full
        return f.localizedString(for: self, relativeTo: Date())
    }
}
