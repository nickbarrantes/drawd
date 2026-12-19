import Foundation
import PencilKit

/// One drawing. A new `revision` marks every change, so nothing else has to compare strokes.
nonisolated struct Cel: Sendable, Equatable {
    let revision: UUID
    let drawing: PKDrawing

    init(revision: UUID = UUID(), drawing: PKDrawing = PKDrawing()) {
        self.revision = revision
        self.drawing = drawing
    }

    /// The drawing of every place that has none. It always has the same revision.
    static let empty = Cel()

    func with(_ drawing: PKDrawing) -> Cel { Cel(drawing: drawing) }

    var isEmpty: Bool { drawing.strokes.isEmpty }

    static func == (a: Cel, b: Cel) -> Bool { a.revision == b.revision }
}

nonisolated extension [Cel] {
    /// All the strokes as one drawing, bottom first.
    var merged: PKDrawing {
        count == 1 ? self[0].drawing : PKDrawing(strokes: flatMap(\.drawing.strokes))
    }
}

/// Where a drawing is in a book. A stroke goes back to the address it was made at.
nonisolated struct CelAddress: Hashable, Sendable {
    /// Nil for a background layer, which has one drawing for all pages.
    var pageID: UUID?
    var layerID: UUID
}
