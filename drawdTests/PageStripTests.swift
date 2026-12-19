import SwiftUI
import Testing
import UIKit
@testable import drawd

/// PGE-22. A fold turns the row of pages into a column, and a column into a row.
struct PageStripTests {
    @Test func theStripMovesAlongThePagesOnly() throws {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: PageControls(model: .test(.drawn(pages: 3))))
        window.isHidden = false
        defer { window.isHidden = true }

        for (width, height) in [(400.0, 96.0), (96.0, 400.0), (400.0, 96.0)] {
            window.frame = CGRect(x: 0, y: 0, width: width, height: height)
            window.layoutIfNeeded()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
            let strip = try #require(window.firstSubview(of: UIScrollView.self))
            #expect(strip.alwaysBounceHorizontal == (width > height))
            #expect(strip.alwaysBounceVertical == (width < height))
        }
    }
}
