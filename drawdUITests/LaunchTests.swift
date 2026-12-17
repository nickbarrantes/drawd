import XCTest

final class LaunchTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheAppLaunchesWithEveryToolInReach() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertEqual(app.state, .runningForeground)

        for name in ["tool-pen", "tool-pencil", "tool-marker", "tool-eraser", "tool-lasso", "ink"] {
            let tool = app.descendants(matching: .any)[name].firstMatch
            XCTAssertTrue(tool.waitForExistence(timeout: 5), name)
            XCTAssertTrue(tool.isHittable, name)
        }

        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = "launch"
        picture.lifetime = .keepAlways
        add(picture)
    }
}
