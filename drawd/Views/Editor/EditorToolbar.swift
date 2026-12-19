import SwiftUI

/// Everything except the pages, in standard toolbars. The system moves them to the
/// side of an iPhone Duo, and moves the ones that do not fit to an overflow menu.
struct EditorToolbar: ToolbarContent {
    var model: EditorViewModel
    @Binding var isInkShown: Bool
    @Binding var areLayersShown: Bool

    private var tools: ToolsViewModel { model.tools }

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Books", systemImage: "chevron.backward") { model.close() }
                .accessibilityIdentifier("close")
        }
        .visibilityPriority(.high)
        ToolbarItem(placement: .topBarLeading) {
            Button("Undo", systemImage: "arrow.uturn.backward") { model.undo() }
                .disabled(!model.history.canUndo)
                .accessibilityIdentifier("undo")
        }
        .visibilityPriority(.high)
        ToolbarItem(placement: .topBarLeading) {
            Button("Redo", systemImage: "arrow.uturn.forward") { model.redo() }
                .disabled(!model.history.canRedo)
                .accessibilityIdentifier("redo")
        }
        ToolbarItem(placement: .topBarTrailing) {
            Toggle("Onion Skin", systemImage: "square.2.layers.3d.bottom.filled", isOn: Bindable(tools).isOnionSkinOn)
                .accessibilityIdentifier("onion-skin")
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Layers", systemImage: "square.3.layers.3d") { areLayersShown.toggle() }
                .accessibilityIdentifier("layers")
                .popover(isPresented: $areLayersShown) { LayersPopover(model: model) }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu("Share", systemImage: "square.and.arrow.up") {
                Button("GIF", systemImage: "photo.stack") { model.share(as: .gif) }
                Button("Video", systemImage: "film") { model.share(as: .video) }
            }
            .accessibilityIdentifier("share")
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu("Book", systemImage: "ellipsis") {
                Picker("Speed", selection: Binding(get: { model.book.speed }, set: { model.edit(.setSpeed($0)) })) {
                    Text("Slow").tag(BookSpeed.slow)
                    Text("Normal").tag(BookSpeed.normal)
                    Text("Fast").tag(BookSpeed.fast)
                }
                Toggle("Draw with Finger", isOn: Bindable(tools).fingersDraw)
            }
            .accessibilityIdentifier("book-menu")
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
