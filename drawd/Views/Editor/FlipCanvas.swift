import OSLog
import PencilKit
import SwiftUI

/// The page a person draws on. See "The one exception is live ink" in CLAUDE.md.
struct FlipCanvas: UIViewRepresentable {
    private static let log = Logger(subsystem: "com.latentactor.drawd", category: "canvas")

    var model: EditorViewModel

    func makeCoordinator() -> CanvasCoordinator {
        CanvasCoordinator(view: PageCanvasView(pageSize: model.shape.size))
    }

    func makeUIView(context: Context) -> PageCanvasView {
        Self.log.notice("canvas made")
        let view = context.coordinator.view
        view.ink.drawingPolicy = .anyInput
        context.coordinator.onDrawing = { [model] address, drawing in
            model.inkChanged(drawing, at: address)
        }
        return view
    }

    func updateUIView(_ view: PageCanvasView, context: Context) {
        context.coordinator.load(model.cel, at: model.address)
    }
}
