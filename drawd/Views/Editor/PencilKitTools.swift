import PencilKit
import SwiftUI

nonisolated extension InkColor {
    var uiColor: UIColor { UIColor(red: red, green: green, blue: blue, alpha: 1) }

    init(_ color: Color.Resolved) {
        self.init(red: Double(min(max(color.red, 0), 1)), green: Double(min(max(color.green, 0), 1)),
                  blue: Double(min(max(color.blue, 0), 1)))
    }
}

extension ToolSettings {
    /// The PencilKit tool. Widths are in page points.
    var pencilKitTool: any PKTool {
        switch tool {
        case .pen: PKInkingTool(.pen, color: color.uiColor, width: pick(3, 7, 16))
        case .pencil: PKInkingTool(.pencil, color: color.uiColor, width: pick(3, 7, 14))
        case .marker: PKInkingTool(.marker, color: color.uiColor, width: pick(10, 24, 48))
        case .eraser: PKEraserTool(.bitmap, width: pick(12, 32, 80))
        case .lasso: PKLassoTool()
        }
    }

    private func pick(_ thin: CGFloat, _ medium: CGFloat, _ thick: CGFloat) -> CGFloat {
        switch width {
        case .thin: thin
        case .medium: medium
        case .thick: thick
        }
    }
}

extension PencilToolSwitch {
    init(_ action: PencilPreferredAction) {
        switch action {
        case .switchEraser: self = .eraser
        case .switchPrevious: self = .previousTool
        default: self = .nothing
        }
    }
}
