import XCTest

extension XCUIApplication {
    /// The app with default preferences, whatever this simulator remembers. A launch argument
    /// hides the stored value, and the app uses its defaults when it cannot read the value.
    static func withDefaultPreferences() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-preferences", "<00>"]
        return app
    }
}
