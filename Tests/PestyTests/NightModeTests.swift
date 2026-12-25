import AppKit
import SwiftUI
import XCTest
@testable import Pesty

/// Renders a real card offscreen in each system appearance and looks at its pixels.
@MainActor
final class NightModeTests: XCTestCase {
    private static let cardSize = NSSize(width: Theme.cardWidth, height: 260)
    private static let readableContrast = 0.5

    /// Darkest and lightest brightness in the card's text area, below the colored header.
    private func bodyBrightness(_ appearance: NSAppearance.Name) throws -> (darkest: Double, lightest: Double, average: Double) {
        let item = ClipItem(type: .text, text: String(repeating: "night mode ", count: 30))
        let view = NSHostingView(rootView: ClipCardView(item: item, index: 0, selected: false))
        view.frame = NSRect(origin: .zero, size: Self.cardSize)
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: appearance)
        window.contentView = view
        view.layoutSubtreeIfNeeded()

        let bitmap = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let scale = Double(bitmap.pixelsHigh) / Self.cardSize.height
        let rows = Int((Theme.headerHeight + 8) * scale)..<Int((Self.cardSize.height - 50) * scale)
        let columns = Int(13 * scale)..<Int((Self.cardSize.width - 13) * scale)
        let samples = rows.flatMap { y in
            columns.compactMap { x in bitmap.colorAt(x: x, y: y)?.usingColorSpace(.deviceGray).map { Double($0.whiteComponent) } }
        }
        return (try XCTUnwrap(samples.min()), try XCTUnwrap(samples.max()), samples.reduce(0, +) / Double(samples.count))
    }

    func testCardsAreDarkWithLightTextInNightMode() throws {
        let night = try bodyBrightness(.darkAqua)
        XCTAssertLessThan(night.average, 0.45)
        XCTAssertGreaterThan(night.lightest - night.darkest, Self.readableContrast)
    }

    func testCardsStayLightWithDarkTextByDay() throws {
        let day = try bodyBrightness(.aqua)
        XCTAssertGreaterThan(day.average, 0.6)
        XCTAssertGreaterThan(day.lightest - day.darkest, Self.readableContrast)
    }
}
