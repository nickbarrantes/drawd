import Foundation
import PencilKit

/// One drawing. A new `revision` marks every change, so nothing else has to compare strokes.
nonisolated struct Cel: Sendable {
    private(set) var revision = UUID()
    private(set) var drawing = PKDrawing()

    func with(_ drawing: PKDrawing) -> Cel {
        var cel = Cel()
        cel.drawing = drawing
        return cel
    }
}

/// Where a drawing is in a book. A stroke goes back to the address it was made at.
nonisolated struct CelAddress: Hashable, Sendable {
    var pageID: UUID
    var layerID: UUID
}
