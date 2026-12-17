/// What a double tap or a squeeze of the Pencil asks for.
nonisolated enum PencilToolSwitch: Equatable, Sendable {
    case eraser
    case previousTool
    case nothing

    /// Switching to the eraser while it is selected goes back to the last tool.
    func nextTool(after settings: ToolSettings) -> DrawingTool {
        switch self {
        case .eraser: settings.tool == .eraser ? settings.previousTool : .eraser
        case .previousTool: settings.previousTool
        case .nothing: settings.tool
        }
    }
}
