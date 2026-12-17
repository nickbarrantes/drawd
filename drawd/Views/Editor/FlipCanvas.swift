import OSLog
import PencilKit
import SwiftUI

/// The page a person draws on.
struct FlipCanvas: UIViewRepresentable {
    private static let log = Logger(subsystem: "com.latentactor.drawd", category: "canvas")

    func makeUIView(context: Context) -> PKCanvasView {
        Self.log.notice("canvas made")
        let canvas = PKCanvasView()
        canvas.drawingPolicy = .anyInput
        canvas.overrideUserInterfaceStyle = .light
        canvas.backgroundColor = .white
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {}
}
