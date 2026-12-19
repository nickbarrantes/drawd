import SwiftUI

/// The layers of the book, top layer first.
struct LayersPopover: View {
    var model: EditorViewModel
    @State private var deleted: Layer?
    @State private var renamed: Layer?
    @State private var name = ""

    private static let box = CGSize(width: 72, height: 54)

    private var layers: [Layer] { model.book.layers.reversed() }

    private var thumbnail: CGSize {
        let page = model.book.shape.size
        let scale = min(Self.box.width / page.width, Self.box.height / page.height)
        return CGSize(width: page.width * scale, height: page.height * scale)
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(layers) { layer in row(layer) }
                    .onMove(perform: move)
            }
            .navigationTitle("Layers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu("Add Layer", systemImage: "plus") {
                        Button("Drawing Layer", systemImage: "square.on.square") {
                            model.edit(.addDrawingLayer(above: model.place.layerID))
                        }
                        Button("Background Layer", systemImage: "photo") { model.edit(.addBackgroundLayer) }
                    }
                    .disabled(!BookEditing.canAddLayer(to: model.book))
                    .accessibilityIdentifier("add-layer")
                }
            }
        }
        .frame(minWidth: 320, idealWidth: 390, minHeight: 360)
        .presentationDetents([.medium, .large])
        .alert("Delete This Layer?", isPresented: isShown($deleted), presenting: deleted) { layer in
            Button("Delete", role: .destructive) { model.edit(.deleteLayer(layer.id)) }
            Button("Cancel", role: .cancel) {}
        } message: { layer in
            Text(layer.isBackground ? "Its drawing goes away." : "Its drawings go away on every page.")
        }
        .alert("Rename Layer", isPresented: isShown($renamed), presenting: renamed) { layer in
            TextField("Name", text: $name)
            Button("Rename") { model.edit(.renameLayer(layer.id, name)) }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func row(_ layer: Layer) -> some View {
        HStack {
            Button { model.edit(.showLayer(layer.id, !layer.isVisible)) } label: {
                Image(systemName: layer.isVisible ? "eye" : "eye.slash")
                    .frame(width: 36, height: 36)
                    .contentShape(.rect)
            }
            .accessibilityLabel(layer.isVisible ? "Hide" : "Show")

            Button { model.select(layer: layer.id) } label: {
                HStack(spacing: 12) {
                    PagePicture(renderer: model.renderer, cels: [model.cel(on: layer)].filter { !$0.isEmpty },
                                page: model.book.shape.size, size: thumbnail, isOpen: layer.id == model.place.layerID)
                        .opacity(layer.isVisible ? 1 : 0.4)
                        .frame(width: Self.box.width)
                    VStack(alignment: .leading) {
                        Text(layer.name)
                        if layer.isBackground {
                            Text("On every page").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if layer.id == model.place.layerID { Image(systemName: "checkmark").foregroundStyle(.tint) }
                }
                .contentShape(.rect)
            }
            .accessibilityValue(model.cel(on: layer).isEmpty ? Text("Empty") : Text(verbatim: ""))
            .accessibilityAddTraits(layer.id == model.place.layerID ? .isSelected : [])
        }
        .buttonStyle(.plain)
        // No context menu: it takes the long press that moves a row, and a drag ends on "Delete".
        .swipeActions(allowsFullSwipe: false) {
            deleteButton(layer)
            Button("Rename", systemImage: "pencil") {
                name = layer.name
                renamed = layer
            }
            .tint(.gray)
        }
    }

    @ViewBuilder private func deleteButton(_ layer: Layer) -> some View {
        if BookEditing.canDeleteLayer(layer.id, from: model.book) {
            // Not the destructive role, which would remove the row before the answer.
            Button("Delete", systemImage: "trash") {
                if model.book.hasInk(layer) { deleted = layer } else { model.edit(.deleteLayer(layer.id)) }
            }
            .tint(.red)
        }
    }

    /// The list shows the top layer first, and a book has the bottom layer first.
    private func move(from source: IndexSet, to row: Int) {
        guard let from = source.first else { return }
        model.edit(.moveLayer(layers[from].id, below: row > 0 ? layers[row - 1].id : nil))
    }

    private func isShown(_ layer: Binding<Layer?>) -> Binding<Bool> {
        Binding(get: { layer.wrappedValue != nil }, set: { if !$0 { layer.wrappedValue = nil } })
    }
}
