import Foundation
import Observation
import PencilKit

/// The open page.
@Observable
final class EditorViewModel {
    let shape: PageShape
    private(set) var address = CelAddress(pageID: UUID(), layerID: UUID())
    private(set) var cel = Cel()

    init(shape: PageShape = .wide) {
        self.shape = shape
    }

    /// Takes a finished change to a drawing. Returns the new revision of that drawing.
    func inkChanged(_ drawing: PKDrawing, at address: CelAddress) -> UUID? {
        guard address == self.address else { return nil }
        cel = cel.with(drawing)
        return cel.revision
    }
}
