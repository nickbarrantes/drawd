import SwiftUI

/// The tools, the ink, and the book menu, in standard toolbars. The system moves them to the
/// side of an iPhone Duo, and moves the ones that do not fit to an overflow menu.
struct EditorToolbar: ToolbarContent {
    var model: EditorViewModel
    @Binding var isInkShown: Bool

    private var tools: ToolsViewModel { model.tools }

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu("Book", systemImage: "ellipsis") {
                Toggle("Draw with Finger", isOn: Bindable(tools).fingersDraw)
            }
        }
        ToolbarItem(placement: .bottomBar) { button(.pen) }
            .visibilityPriority(.high)
        ToolbarItem(placement: .bottomBar) { button(.pencil) }
        ToolbarItem(placement: .bottomBar) { button(.marker) }
        ToolbarItem(placement: .bottomBar) { button(.eraser) }
            .visibilityPriority(.high)
        ToolbarItem(placement: .bottomBar) { button(.lasso) }
        ToolbarItem(placement: .bottomBar) {
            Button { isInkShown.toggle() } label: {
                Label {
                    Text("Ink")
                } icon: {
                    // The ring keeps dark ink visible on a dark toolbar, and light ink on a light one.
                    Image(systemName: "circle.circle.fill")
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.gray, Color(tools.settings.color.uiColor))
                }
            }
            .accessibilityIdentifier("ink")
            .popover(isPresented: $isInkShown) { InkPopover(model: model) }
        }
        .visibilityPriority(.high)
    }

    private func button(_ tool: DrawingTool) -> some View {
        Toggle(isOn: Binding(get: { tools.settings.tool == tool }, set: { _ in tools.select(tool) })) {
            Label(tool.title, systemImage: tool.symbol)
        }
        .accessibilityIdentifier("tool-\(tool.rawValue)")
    }
}

private extension DrawingTool {
    var title: LocalizedStringKey {
        switch self {
        case .pen: "Pen"
        case .pencil: "Pencil"
        case .marker: "Marker"
        case .eraser: "Eraser"
        case .lasso: "Lasso"
        }
    }

    var symbol: String {
        switch self {
        case .pen: "pencil.tip"
        case .pencil: "pencil"
        case .marker: "highlighter"
        case .eraser: "eraser"
        case .lasso: "lasso"
        }
    }
}
