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
        context.coordinator.onDrawing = { [model] address, drawing in
            model.inkChanged(drawing, at: address)
        }
        context.coordinator.onSelection = { [model] in model.selectionChanged($0) }
        context.coordinator.onPencil = { [model] in model.tools.sawPencil() }
        return view
    }

    func updateUIView(_ view: PageCanvasView, context: Context) {
        context.coordinator.load(model.cel, at: model.address, selecting: model.selectedStrokes)
        context.coordinator.use(model.tools.settings)
        context.coordinator.setFingersDraw(model.tools.fingersDraw)
    }
}
