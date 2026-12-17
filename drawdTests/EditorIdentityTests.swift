import PencilKit
import SwiftUI
import Testing
import UIKit
@testable import drawd

/// LAY-3. Resizes the editor as a fold, an unfold, and a rotation do. A real fold also moves
/// the app to the other display, which no unit test can do.
struct EditorIdentityTests {
    @Test func aChangeOfSizeKeepsTheSameCanvasAndItsStrokes() throws {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: EditorView(services: AppServices(preferences: MemoryPreferenceStore())))
        window.isHidden = false
        defer { window.isHidden = true }

        func resize(_ width: CGFloat, _ height: CGFloat) {
            window.frame = CGRect(x: 0, y: 0, width: width, height: height)
            window.layoutIfNeeded()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
        }

        resize(466, 678)
        let canvas = try #require(window.firstSubview(of: PKCanvasView.self))
        canvas.drawing = PKDrawing(strokes: [.line()])
        let firstSize = canvas.bounds.size

        for (width, height) in [(669.0, 951.0), (951.0, 669.0), (678.0, 466.0), (466.0, 678.0)] {
            resize(width, height)
            let current = try #require(window.firstSubview(of: PKCanvasView.self))
            #expect(current === canvas)
            #expect(current.drawing.strokes.count == 1)
            #expect(current.bounds.width > 0 && current.bounds.height > 0)
        }
        #expect(canvas.bounds.size == firstSize)
    }
}
