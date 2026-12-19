import XCTest

final class LaunchTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// LAY-5, LAY-6. The other tools can be in the overflow menu on a small display.
    @MainActor
    func testTheMostUsedControlsAreInReach() {
        let app = XCUIApplication.withDefaultPreferences()
        app.launch()
        XCTAssertEqual(app.state, .runningForeground)
        let newBook = app.buttons["new-book"]
        if newBook.waitForExistence(timeout: 3) { newBook.tap() }

        for name in ["close", "undo", "tool-pen", "tool-eraser", "ink", "play", "next", "page"] {
            let control = app.descendants(matching: .any)[name].firstMatch
            XCTAssertTrue(control.waitForExistence(timeout: 5), name)
            XCTAssertTrue(control.isHittable, name)
        }

        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = "launch"
        picture.lifetime = .keepAlways
        add(picture)
    }
}
