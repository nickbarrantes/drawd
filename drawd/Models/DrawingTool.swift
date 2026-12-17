import CoreGraphics

nonisolated enum DrawingTool: String, Codable, CaseIterable, Sendable {
    case pen, pencil, marker, eraser, lasso
}

nonisolated enum InkWidth: String, Codable, CaseIterable, Sendable {
    case thin, medium, thick
}

/// A color that can be saved. PencilKit strokes keep their own copy.
nonisolated struct InkColor: Hashable, Codable, Sendable {
    var red: Double
    var green: Double
    var blue: Double

    static let palette: [InkColor] = [
        InkColor(red: 0, green: 0, blue: 0),
        InkColor(red: 0.45, green: 0.45, blue: 0.48),
        InkColor(red: 0.86, green: 0.16, blue: 0.16),
        InkColor(red: 0.96, green: 0.55, blue: 0.10),
        InkColor(red: 0.98, green: 0.80, blue: 0.14),
        InkColor(red: 0.18, green: 0.62, blue: 0.32),
        InkColor(red: 0.13, green: 0.42, blue: 0.86),
        InkColor(red: 0.52, green: 0.27, blue: 0.75),
    ]
    static let black = palette[0]
}

/// What the next stroke looks like.
nonisolated struct ToolSettings: Equatable, Codable, Sendable {
    var tool = DrawingTool.pen
    var previousTool = DrawingTool.eraser
    var width = InkWidth.medium
    var color = InkColor.black

    mutating func select(_ newTool: DrawingTool) {
        guard newTool != tool else { return }
        previousTool = tool
        tool = newTool
    }
}
