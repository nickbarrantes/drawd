import XCTest

/// Only a real touch shows how PencilKit joins a new stroke to the drawing on a canvas, so no
/// unit test can do these.
final class FlipBookTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openNewBook() {
        app = XCUIApplication.withDefaultPreferences()
        app.launch()
        let newBook = app.buttons["new-book"]
        if newBook.waitForExistence(timeout: 3) { newBook.tap() }
        XCTAssertTrue(page.waitForExistence(timeout: 5))
    }

    @MainActor private var page: XCUIElement { app.descendants(matching: .any)["page"].firstMatch }

    @MainActor
    private func draw(at x: CGFloat) {
        page.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.45))
            .press(forDuration: 0.05, thenDragTo: page.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.55)))
    }

    @MainActor
    private func expect(strokes: Int, _ message: String, line: UInt = #line) {
        let isRight = expectation(for: NSPredicate(format: "value BEGINSWITH %@", "\(strokes) "), evaluatedWith: page)
        XCTAssertEqual(XCTWaiter().wait(for: [isRight], timeout: 5), .completed,
                       "\(message): \(String(describing: page.value))", line: line)
    }

    @MainActor
    func testEveryPageKeepsItsOwnInk() {
        openNewBook()
        draw(at: 0.2)
        expect(strokes: 1, "page 1")
        for number in 2...4 {
            app.buttons["next"].tap()
            expect(strokes: 0, "page \(number) is new")
            draw(at: 0.2 + 0.15 * CGFloat(number - 1))
            expect(strokes: 1, "page \(number) has its own stroke only")
        }

        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = "editor"
        picture.lifetime = .keepAlways
        add(picture)

        app.buttons["undo"].tap()
        expect(strokes: 0, "undo takes the stroke away")
        draw(at: 0.5)
        expect(strokes: 1, "a new stroke does not bring the old one back")

        app.buttons["play"].tap()
        app.buttons["play"].tap()
        expect(strokes: 1, "the same page shows after playback")

        app.buttons["close"].tap()
        let book = app.buttons["book"].firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 5))
        book.tap()
        XCTAssertTrue(page.waitForExistence(timeout: 5))
        expect(strokes: 1, "page 1 after the book opens again")
        XCTAssertTrue(app.buttons["Page 1 of 4"].exists)
    }

    /// The drawing layer is above the ink here, and must not take its touches.
    @MainActor
    func testABackgroundLayerTakesInkUnderTheOtherLayer() {
        openNewBook()
        draw(at: 0.3)
        expect(strokes: 1, "the drawing layer")
        app.buttons["layers"].tap()
        app.buttons["add-layer"].tap()
        app.buttons["Background Layer"].tap()
        expect(strokes: 0, "the background layer is new")
        // A tap outside closes a popover and a sheet.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.1)).tap()
        XCTAssertTrue(app.buttons["add-layer"].waitForNonExistence(timeout: 5))
        draw(at: 0.6)
        expect(strokes: 1, "the background layer")
        app.buttons["next"].tap()
        expect(strokes: 1, "the background is on the next page too")
    }

    /// A context menu on a row took the long press, and the drag ended on its "Delete".
    @MainActor
    func testADragMovesALayer() {
        openNewBook()
        app.buttons["layers"].tap()
        app.buttons["add-layer"].tap()
        app.buttons["Background Layer"].tap()
        let background = app.buttons["Background 1, On every page"]
        let drawing = app.buttons["Layer 1"]
        XCTAssertTrue(background.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(background.frame.minY, drawing.frame.minY)
        let top = drawing.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).withOffset(CGVector(dx: 0, dy: -20))
        background.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            .press(forDuration: 0.8, thenDragTo: top, withVelocity: .slow, thenHoldForDuration: 0.5)
        let isMoved = expectation(for: NSPredicate { _, _ in background.frame.minY < drawing.frame.minY }, evaluatedWith: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [isMoved], timeout: 5), .completed)
    }

    /// The swipe that flips a page must not take a line from a finger that draws.
    @MainActor
    func testAFingerDrawsSideways() {
        openNewBook()
        func line(from start: CGFloat, to end: CGFloat) {
            page.coordinate(withNormalizedOffset: CGVector(dx: start, dy: 0.5))
                .press(forDuration: 0.05, thenDragTo: page.coordinate(withNormalizedOffset: CGVector(dx: end, dy: 0.5)))
        }
        line(from: 0.2, to: 0.8)
        expect(strokes: 1, "left to right")
        line(from: 0.8, to: 0.2)
        expect(strokes: 2, "right to left")
    }

    @MainActor
    func testADragAlongTheStripOpensThePageInTheMiddle() {
        openNewBook()
        draw(at: 0.3)
        app.buttons["next"].tap()
        for x in [0.4, 0.6] { draw(at: x) }
        expect(strokes: 2, "page 2")
        let open = app.buttons["Page 2 of 2"]
        let start = open.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.02, thenDragTo: start.withOffset(CGVector(dx: open.frame.width, dy: open.frame.height)))
        expect(strokes: 1, "the strip went back to page 1")
        XCTAssertTrue(app.buttons["Page 1 of 2"].isSelected)
    }
}
