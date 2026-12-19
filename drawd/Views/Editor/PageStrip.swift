import SwiftUI

/// Every page, small. The page in the middle is the open one, so a drag is a thumb on the edge
/// of a flip book.
struct PageStrip: View {
    var model: EditorViewModel
    var axis: Axis

    @State private var middle: Page.ID?
    /// True while the strip moves because a person drags it. A move by code must not change the
    /// open page.
    @State private var isDragged = false

    private static let thickness: CGFloat = 60

    private var thumbnail: CGSize {
        let page = model.book.shape.size
        let scale = Self.thickness / (axis == .horizontal ? page.height : page.width)
        return CGSize(width: page.width * scale, height: page.height * scale)
    }

    var body: some View {
        GeometryReader { proxy in
            let room = axis == .horizontal ? proxy.size.width - thumbnail.width : proxy.size.height - thumbnail.height
            ScrollView(axis == .horizontal ? .horizontal : .vertical) {
                pages
                    .scrollTargetLayout()
                    .reorderContainer(for: Page.self) { move($0) }
            }
            .scrollIndicators(.hidden)
            .contentMargins(axis == .horizontal ? .horizontal : .vertical, max(room / 2, 0), for: .scrollContent)
            .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
            .scrollPosition(id: $middle, anchor: .center)
            .onScrollPhaseChange { _, phase in
                switch phase {
                case .interacting: isDragged = true
                case .idle, .animating: isDragged = false
                default: break
                }
            }
        }
        .onAppear { middle = model.place.pageID }
        .onChange(of: middle) {
            if isDragged, let middle, middle != model.place.pageID { model.go(to: middle) }
        }
        .onChange(of: model.place.pageID) { _, page in
            if !isDragged { withAnimation(.snappy(duration: 0.2)) { middle = page } }
        }
        .sensoryFeedback(.selection, trigger: model.place.pageID)
    }

    @ViewBuilder private var pages: some View {
        if axis == .horizontal {
            LazyHStack(spacing: 8) { items }.frame(maxHeight: .infinity)
        } else {
            LazyVStack(spacing: 8) { items }.frame(maxWidth: .infinity)
        }
    }

    private var items: some DynamicViewContent {
        ForEach(model.book.pages) { page in
            PageThumbnail(renderer: model.renderer, cels: model.book.visibleCels(on: page), page: model.book.shape.size,
                          size: thumbnail, hold: page.hold, isOpen: page.id == model.place.pageID)
                .onTapGesture { model.go(to: page.id) }
                .contextMenu { PageMenu(model: model, page: page) }
                .accessibilityElement()
                .accessibilityLabel(label(page))
                .accessibilityAddTraits(page.id == model.place.pageID ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier("page-thumbnail")
        }
        .reorderable()
    }

    private func label(_ page: Page) -> Text {
        let number = (model.book.pageIndex(page.id) ?? 0) + 1
        return page.hold == 1
            ? Text("Page \(number) of \(model.book.pages.count)")
            : Text("Page \(number) of \(model.book.pages.count), held for \(page.hold) beats")
    }

    private func move(_ difference: ReorderDifference<Page.ID, ReorderableSingleCollectionIdentifier>) {
        guard let id = difference.sources.first else { return }
        switch difference.destination.position {
        case .before(let next): model.edit(.movePage(id, before: next))
        case .end: model.edit(.movePage(id, before: nil))
        @unknown default: break
        }
    }
}

private struct PageMenu: View {
    var model: EditorViewModel
    var page: Page

    var body: some View {
        Button("Duplicate", systemImage: "plus.square.on.square") { model.edit(.duplicatePage(page.id)) }
            .disabled(!BookEditing.canAddPage(to: model.book))
        Button("Insert Page After", systemImage: "plus") { model.edit(.addPage(after: page.id)) }
            .disabled(!BookEditing.canAddPage(to: model.book))
        Picker(selection: Binding(get: { page.hold }, set: { model.edit(.setHold(page.id, $0)) })) {
            ForEach(BookEditing.holds, id: \.self) { Text("\($0) beats").tag($0) }
        } label: {
            Label("Hold", systemImage: "timer")
        }
        .pickerStyle(.menu)
        Button("Delete", systemImage: "trash", role: .destructive) { model.edit(.deletePage(page.id)) }
            .disabled(!BookEditing.canDeletePage(from: model.book))
    }
}

/// One small page.
private struct PageThumbnail: View {
    var renderer: any PageRendering
    var cels: [Cel]
    var page: CGSize
    var size: CGSize
    var hold: Int
    var isOpen: Bool

    @State private var picture: CGImage?
    @Environment(\.displayScale) private var scale

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.white
            if let picture, !cels.isEmpty {
                Image(decorative: picture, scale: scale).resizable()
            }
            if hold > 1 {
                Text("×\(hold)")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .background(.black.opacity(0.6), in: .capsule)
                    .padding(3)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(.rect(cornerRadius: 5))
        .overlay {
            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(isOpen ? AnyShapeStyle(.tint) : AnyShapeStyle(.gray.opacity(0.4)), lineWidth: isOpen ? 3 : 1)
        }
        .contentShape(.rect)
        .task(id: cels.map(\.revision)) {
            guard !cels.isEmpty else { return }
            let pixels = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
            if let picture = await renderer.picture(of: cels, page: page, size: pixels, cached: true), !Task.isCancelled {
                self.picture = picture
            }
        }
    }
}
