import Foundation
import PencilKit

/// One change to a book.
nonisolated enum BookEdit: Sendable {
    case draw(PKDrawing, CelAddress)
    case addPage(after: Page.ID)
    case duplicatePage(Page.ID)
    case deletePage(Page.ID)
    /// Nil moves the page to the end.
    case movePage(Page.ID, before: Page.ID?)
    case setHold(Page.ID, Int)
    case setSpeed(BookSpeed)
    case addDrawingLayer(above: Layer.ID)
    case addBackgroundLayer
    case deleteLayer(Layer.ID)
    case renameLayer(Layer.ID, String)
    case showLayer(Layer.ID, Bool)
    /// Nil moves the layer to the top.
    case moveLayer(Layer.ID, below: Layer.ID?)
}

/// Every change to a book, and every limit on one.
nonisolated enum BookEditing {
    static let pageLimit = 720
    static let layerLimit = 5
    static let holds = 1...12

    /// The book after a change, and the place to show. Nil if the change does nothing or is not
    /// allowed. `place` is what shows now.
    static func apply(_ edit: BookEdit, to book: Book, at place: BookPlace) -> (book: Book, place: BookPlace)? {
        var book = book
        var place = place

        switch edit {
        case .draw(let drawing, let address):
            guard let layer = book.layerIndex(address.layerID) else { return nil }
            if book.layers[layer].isBackground {
                book.layers[layer].kind = .background(Cel(drawing: drawing))
            } else {
                guard let pageID = address.pageID, let page = book.pageIndex(pageID) else { return nil }
                book.pages[page].cels[address.layerID] = Cel(drawing: drawing)
                place.pageID = pageID
            }
            place.layerID = address.layerID

        case .addPage(let id):
            guard canAddPage(to: book), let index = book.pageIndex(id) else { return nil }
            let page = Page()
            book.pages.insert(page, at: index + 1)
            place.pageID = page.id

        case .duplicatePage(let id):
            guard canAddPage(to: book), let index = book.pageIndex(id) else { return nil }
            var page = book.pages[index]
            page.id = UUID()
            book.pages.insert(page, at: index + 1)
            place.pageID = page.id

        case .deletePage(let id):
            guard canDeletePage(from: book), let index = book.pageIndex(id) else { return nil }
            book.pages.remove(at: index)
            if place.pageID == id { place.pageID = book.pages[min(index, book.pages.count - 1)].id }

        case .movePage(let id, let next):
            guard id != next, let from = book.pageIndex(id) else { return nil }
            let page = book.pages.remove(at: from)
            let to = next.flatMap(book.pageIndex) ?? book.pages.count
            guard to != from else { return nil }
            book.pages.insert(page, at: to)
            place.pageID = id

        case .setHold(let id, let hold):
            guard holds.contains(hold), let index = book.pageIndex(id), book.pages[index].hold != hold else { return nil }
            book.pages[index].hold = hold
            place.pageID = id

        case .setSpeed(let speed):
            guard speed != book.speed else { return nil }
            book.speed = speed

        case .addDrawingLayer(let id):
            guard canAddLayer(to: book), let index = book.layerIndex(id) else { return nil }
            let layer = Layer(name: newName("Layer", in: book))
            book.layers.insert(layer, at: index + 1)
            place.layerID = layer.id

        case .addBackgroundLayer:
            guard canAddLayer(to: book) else { return nil }
            let layer = Layer(name: newName("Background", in: book), kind: .background(.empty))
            book.layers.insert(layer, at: 0)
            place.layerID = layer.id

        case .deleteLayer(let id):
            guard canDeleteLayer(id, from: book), let index = book.layerIndex(id) else { return nil }
            book.layers.remove(at: index)
            for page in book.pages.indices { book.pages[page].cels[id] = nil }
            if place.layerID == id { place.layerID = book.layers[max(index - 1, 0)].id }

        case .renameLayer(let id, let name):
            let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, let index = book.layerIndex(id), book.layers[index].name != name else { return nil }
            book.layers[index].name = name

        case .showLayer(let id, let isVisible):
            guard let index = book.layerIndex(id), book.layers[index].isVisible != isVisible else { return nil }
            book.layers[index].isVisible = isVisible

        case .moveLayer(let id, let above):
            guard id != above, let from = book.layerIndex(id) else { return nil }
            let layer = book.layers.remove(at: from)
            let to = above.flatMap(book.layerIndex) ?? book.layers.count
            guard to != from else { return nil }
            book.layers.insert(layer, at: to)
        }
        return (book, place)
    }

    static func canAddPage(to book: Book) -> Bool { book.pages.count < pageLimit }
    static func canDeletePage(from book: Book) -> Bool { book.pages.count > 1 }
    static func canAddLayer(to book: Book) -> Bool { book.layers.count < layerLimit }

    /// The last drawing layer stays.
    static func canDeleteLayer(_ id: Layer.ID, from book: Book) -> Bool {
        book.layers.contains { $0.id != id && !$0.isBackground }
    }

    private static func newName(_ word: String, in book: Book) -> String {
        let names = Set(book.layers.map(\.name))
        return (1...).lazy.map { "\(word) \($0)" }.first { !names.contains($0) }!
    }
}
