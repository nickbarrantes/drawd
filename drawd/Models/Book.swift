import Foundation

/// One animation. A value, so a copy of it is an undo step.
nonisolated struct Book: Identifiable, Sendable {
    let id: UUID
    var title: String
    let shape: PageShape
    var speed = BookSpeed.normal
    /// Bottom layer first. At least one is a drawing layer.
    var layers: [Layer]
    /// Never empty.
    var pages: [Page]
    let createdAt: Date
    var editedAt: Date
    /// Drawing files that did not open. They stay on disk as long as the book does.
    var unreadableDrawings: Set<UUID> = []

    init(id: UUID = UUID(), title: String = "", shape: PageShape = .wide,
         layers: [Layer] = [Layer(name: "Layer 1")], pages: [Page] = [Page()], createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.shape = shape
        self.layers = layers
        self.pages = pages
        self.createdAt = createdAt
        editedAt = createdAt
    }
}

nonisolated enum BookSpeed: Int, CaseIterable, Sendable {
    case slow = 6, normal = 12, fast = 24

    var beatsPerSecond: Int { rawValue }
}

nonisolated struct Layer: Identifiable, Sendable {
    enum Kind: Sendable {
        case drawing
        case background(Cel)
    }

    var id = UUID()
    var name: String
    var isVisible = true
    var kind = Kind.drawing

    var isBackground: Bool {
        if case .background = kind { true } else { false }
    }
}

nonisolated struct Page: Identifiable, Sendable {
    var id = UUID()
    /// How many beats the page stays on screen.
    var hold = 1
    /// By layer. No entry is an empty drawing.
    var cels: [Layer.ID: Cel] = [:]
}

/// What a person looks at: one page, and the layer that takes the ink.
nonisolated struct BookPlace: Equatable, Sendable {
    var pageID: Page.ID
    var layerID: Layer.ID
}

nonisolated extension Book {
    func pageIndex(_ id: Page.ID) -> Int? { pages.firstIndex { $0.id == id } }
    func layerIndex(_ id: Layer.ID) -> Int? { layers.firstIndex { $0.id == id } }
    func layer(_ id: Layer.ID) -> Layer? { layers.first { $0.id == id } }

    func address(of place: BookPlace) -> CelAddress {
        CelAddress(pageID: layer(place.layerID)?.isBackground == true ? nil : place.pageID,
                   layerID: place.layerID)
    }

    func cel(at address: CelAddress) -> Cel {
        guard let layer = layer(address.layerID) else { return .empty }
        if case .background(let cel) = layer.kind { return cel }
        return pages.first { $0.id == address.pageID }?.cels[layer.id] ?? .empty
    }

    func cel(of layer: Layer, on page: Page) -> Cel {
        if case .background(let cel) = layer.kind { cel } else { page.cels[layer.id] ?? .empty }
    }

    /// What a page looks like: the drawings of the layers that show, bottom first.
    func visibleCels(on page: Page) -> [Cel] {
        layers.filter(\.isVisible).map { cel(of: $0, on: page) }.filter { !$0.isEmpty }
    }

    /// No drawing layer has a stroke on the page, not even a hidden one.
    func isEmpty(_ page: Page) -> Bool { page.cels.values.allSatisfy(\.isEmpty) }

    func hasInk(_ layer: Layer) -> Bool {
        if case .background(let cel) = layer.kind { return !cel.isEmpty }
        return pages.contains { $0.cels[layer.id]?.isEmpty == false }
    }

    /// The book has no drawing at all, and none that failed to open.
    var isBlank: Bool { unreadableDrawings.isEmpty && !layers.contains(where: hasInk) }

    var firstPlace: BookPlace {
        BookPlace(pageID: pages[0].id, layerID: (layers.last { !$0.isBackground } ?? layers[0]).id)
    }
}
