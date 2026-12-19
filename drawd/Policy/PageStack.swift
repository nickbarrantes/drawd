import PencilKit

/// What shows around the live ink, bottom to top: `under`, the onion skin, `below`, the ink,
/// `above`.
nonisolated struct PageStack: Equatable, Sendable {
    var under: [Cel] = []
    var pageBefore: [Cel] = []
    var pageAfter: [Cel] = []
    var below: [Cel] = []
    var above: [Cel] = []
    /// False when the layer that takes the ink is hidden.
    var isInkVisible = true

    /// The onion skin goes under the lowest drawing layer. It does not show while a background
    /// layer takes the ink, and it does not wrap at either end of the book.
    static func make(_ book: Book, at place: BookPlace, onionSkin: Bool) -> PageStack {
        guard let pageIndex = book.pageIndex(place.pageID),
              let active = book.layerIndex(place.layerID) else { return PageStack() }
        let page = book.pages[pageIndex]
        let onionSlot = min(book.layers.firstIndex { $0.isVisible && !$0.isBackground } ?? active, active)

        func cels(_ range: Range<Int>) -> [Cel] {
            book.layers[range].filter(\.isVisible).map { book.cel(of: $0, on: page) }.filter { !$0.isEmpty }
        }
        func skin(_ index: Int) -> [Cel] {
            guard onionSkin, book.pages.indices.contains(index), !book.layers[active].isBackground else { return [] }
            return book.layers.filter { $0.isVisible && !$0.isBackground }
                .compactMap { book.pages[index].cels[$0.id] }.filter { !$0.isEmpty }
        }
        return PageStack(under: cels(0..<onionSlot),
                         pageBefore: skin(pageIndex - 1), pageAfter: skin(pageIndex + 1),
                         below: cels(onionSlot..<active),
                         above: cels((active + 1)..<book.layers.count),
                         isInkVisible: book.layers[active].isVisible)
    }

    /// The page before in red, and the page after in blue.
    var onionSkin: PKDrawing? {
        guard !pageBefore.isEmpty || !pageAfter.isEmpty else { return nil }
        return PKDrawing(strokes: Self.tint(pageBefore, .systemRed) + Self.tint(pageAfter, .systemBlue))
    }

    private static func tint(_ cels: [Cel], _ color: UIColor) -> [PKStroke] {
        let color = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        return cels.flatMap(\.drawing.strokes).map { stroke in
            var stroke = stroke
            stroke.ink = PKInk(stroke.ink.inkType, color: color)
            return stroke
        }
    }
}
