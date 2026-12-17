import Foundation
import Testing
@testable import drawd

struct AppConfigurationTests {
    /// APP-1. Two windows could edit the same book.
    @Test func theAppHasOneWindow() throws {
        let manifest = try #require(
            Bundle.main.object(forInfoDictionaryKey: "UIApplicationSceneManifest") as? [String: Any])
        #expect(manifest["UIApplicationSupportsMultipleScenes"] as? Bool == false)
    }
}
