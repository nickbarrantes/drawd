import Foundation
import Observation
import PencilKit

/// The open page.
@Observable
final class EditorViewModel {
    let shape: PageShape
    let tools: ToolsViewModel
    private(set) var address = CelAddress(pageID: UUID(), layerID: UUID())
    private(set) var cel = Cel()
    private(set) var selectedStrokes: Set<UUID> = []

    init(services: AppServices, shape: PageShape = .wide) {
        self.shape = shape
        tools = ToolsViewModel(store: services.preferences)
    }

    /// Takes a finished change to a drawing. Returns the new revision of that drawing.
    func inkChanged(_ drawing: PKDrawing, at address: CelAddress) -> UUID? {
        guard address == self.address else { return nil }
        cel = cel.with(drawing)
        return cel.revision
    }

    func selectionChanged(_ strokes: Set<UUID>) {
        guard strokes != selectedStrokes else { return }
        selectedStrokes = strokes
    }

    /// Sets the color of the next stroke, and of the strokes that are selected now.
    func pick(_ color: InkColor) {
        tools.select(color)
        guard !selectedStrokes.isEmpty else { return }
        let result = StrokeRecoloring.recolor(cel.drawing, strokes: selectedStrokes, to: color.uiColor)
        cel = cel.with(result.drawing)
        selectedStrokes = result.strokes
    }
}
