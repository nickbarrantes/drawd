import Foundation
import PencilKit

nonisolated enum StrokeRecoloring {
    /// Changes the color of some strokes. Everything else about how they look, and their order,
    /// stays. Also returns the new IDs of those strokes: the canvas keeps showing the old color
    /// of a stroke whose ID it already knows.
    static func recolor(_ drawing: PKDrawing, strokes ids: Set<UUID>,
                        to color: UIColor) -> (drawing: PKDrawing, strokes: Set<UUID>) {
        // A drawing made again from the same strokes is not equal to the first one.
        guard drawing.strokes.contains(where: { ids.contains($0.id) }) else { return (drawing, ids) }
        var newIDs: Set<UUID> = []
        let strokes = drawing.strokes.map { stroke in
            guard ids.contains(stroke.id) else { return stroke }
            let new = PKStroke(ink: PKInk(stroke.ink.inkType, color: color), path: stroke.path,
                               transform: stroke.transform, mask: stroke.mask,
                               randomSeed: stroke.randomSeed, id: UUID(),
                               renderGroupID: stroke.renderGroupID, renderState: stroke.renderState)
            newIDs.insert(new.id)
            return new
        }
        return (PKDrawing(strokes: strokes), newIDs)
    }
}
