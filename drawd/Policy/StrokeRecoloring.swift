import Foundation
import PencilKit

nonisolated enum StrokeRecoloring {
    /// Changes the color of some strokes. Everything else about them, and their order, stays.
    static func recolor(_ drawing: PKDrawing, strokes ids: Set<UUID>, to color: UIColor) -> PKDrawing {
        // A drawing made again from the same strokes is not equal to the first one.
        guard drawing.strokes.contains(where: { ids.contains($0.id) }) else { return drawing }
        return PKDrawing(strokes: drawing.strokes.map { stroke in
            guard ids.contains(stroke.id) else { return stroke }
            var stroke = stroke
            stroke.ink = PKInk(stroke.ink.inkType, color: color)
            return stroke
        })
    }
}
