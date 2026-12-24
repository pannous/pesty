import XCTest
@testable import Pesty

final class MacPasteRulesTests: XCTestCase {
    private var rules = MacPasteRules()

    private func actions(_ inputs: [(MacPasteRules.Input, TimeInterval)]) -> [MacPasteRules.Action] {
        inputs.compactMap { rules.handle($0.0, at: $0.1) }
    }

    func testDraggingAndDoubleClickingCopyButASingleClickDoesNot() {
        XCTAssertEqual(actions([(.mouseUp(clickCount: 1), 1)]), [])
        XCTAssertEqual(actions([(.mouseDragged, 2), (.mouseUp(clickCount: 1), 3)]), [.copy])
        XCTAssertEqual(actions([(.mouseUp(clickCount: 1), 4)]), [])
        XCTAssertEqual(actions([(.mouseUp(clickCount: 2), 5)]), [.copy])
    }

    func testPausedDoesNothingAndForgetsAPendingPaste() {
        XCTAssertEqual(actions([(.dictationBarSeen, 10), (.clipboardChanged, 10.1)]), [])
        rules.isPaused = true
        XCTAssertEqual(actions([(.mouseDragged, 11), (.mouseUp(clickCount: 2), 11), (.tick, 12)]), [])
        rules.isPaused = false
        XCTAssertEqual(actions([(.tick, 13), (.mouseUp(clickCount: 1), 14)]), [])
        XCTAssertEqual(actions([(.mouseUp(clickCount: 2), 15)]), [.copy])
    }

    func testDictationCopyIsPastedOnceAfterADelay() {
        XCTAssertEqual(actions([(.dictationBarSeen, 10), (.clipboardChanged, 10.5), (.tick, 10.6)]), [])
        XCTAssertEqual(actions([(.tick, 10.9), (.tick, 11)]), [.paste])
    }

    func testOrdinaryCopyIsNotPasted() {
        XCTAssertEqual(actions([(.clipboardChanged, 10), (.tick, 11)]), [])
        XCTAssertEqual(actions([(.dictationBarSeen, 20), (.clipboardChanged, 25), (.tick, 26)]), [])
    }

    func testDictationThatPastedItselfIsNotPastedTwice() {
        XCTAssertEqual(actions([(.dictationBarSeen, 10), (.clipboardChanged, 10.1), (.pasteKey, 10.2), (.tick, 11)]), [])
    }

    func testCopyingWhileTheDictationBarIsOpenDoesNotPasteOverTheSelection() {
        XCTAssertEqual(actions([(.dictationBarSeen, 10), (.copyKey, 10.1), (.clipboardChanged, 10.2), (.tick, 11)]), [])
    }
}
