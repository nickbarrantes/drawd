import Foundation
import PencilKit
import Testing
@testable import drawd

final class BookStoreTests {
    private let root = URL.temporaryDirectory.appending(path: "drawdTests-\(UUID())")
    private let files = FileManager.default
    private var store: BookStore { BookStore(root: root) }

    deinit { try? FileManager.default.removeItem(at: root) }

    private func drawings(_ book: Book) throws -> [String] {
        try files.contentsOfDirectory(atPath: root.appending(path: "\(book.id)/drawings").path)
    }

    private func revisions(_ book: Book) -> [[UUID]] {
        book.pages.map { page in book.layers.map { book.cel(of: $0, on: page).revision } }
    }

    @Test func aBookComesBackWhole() async throws {
        var book = Book.drawn(pages: 3)
        book.title = "Cat"
        book.speed = .fast
        book.pages[1].hold = 5
        book.layers[0].isVisible = false
        book = try #require(book.after(.addBackgroundLayer)).book
        book = try #require(book.after(.draw(PKDrawing(strokes: [.line(), .line()]),
                                             CelAddress(pageID: nil, layerID: book.layers[0].id)))).book
        book.pages.append(Page())
        try await store.save(book)

        let loaded = try await store.load(book.id)
        #expect(loaded.title == "Cat")
        #expect(loaded.speed == .fast)
        #expect(loaded.pages.map(\.id) == book.pages.map(\.id))
        #expect(loaded.pages.map(\.hold) == [1, 5, 1, 1])
        #expect(loaded.layers.map(\.name) == book.layers.map(\.name))
        #expect(loaded.layers.map(\.isVisible) == [true, false])
        #expect(revisions(loaded) == revisions(book))
        #expect(loaded.cel(of: loaded.layers[0], on: loaded.pages[0]).drawing.strokes.count == 2)
        #expect(loaded.unreadableDrawings.isEmpty)
        #expect(try drawings(book).count == 4)
    }

    @Test func anUndoneDrawingIsWrittenAgain() async throws {
        let first = Book.drawn(pages: 1)
        let address = CelAddress(pageID: first.pages[0].id, layerID: first.layers[0].id)
        let second = try #require(first.after(.draw(PKDrawing(strokes: [.line(), .line()]), address))).book
        try await store.save(first)
        try await store.save(second)
        #expect(try drawings(first).count == 1, "the old file is gone")
        try await store.save(first)
        #expect(try await store.load(first.id).cel(at: address).drawing.strokes.count == 1)
    }

    @Test func aSaveThatStopsLeavesTheOldBook() async throws {
        let first = Book.drawn(pages: 1)
        let second = try #require(first.after(.duplicatePage(first.pages[0].id))).book
        let changed = try #require(second.after(.draw(PKDrawing(strokes: [.line(), .line()]),
                                                      second.address(of: second.firstPlace)))).book
        try await store.save(first)
        try await store.writeDrawings(of: changed)
        let loaded = try await store.load(first.id)
        #expect(revisions(loaded) == revisions(first))
        #expect(loaded.unreadableDrawings.isEmpty)
    }

    @Test func aDamagedDrawingIsEmptyAndItsFileStays() async throws {
        let book = Book.drawn(pages: 2)
        try await store.save(book)
        let address = book.address(of: book.firstPlace)
        let damaged = book.cel(at: address).revision
        let file = root.appending(path: "\(book.id)/drawings/\(damaged.uuidString).drawing")
        try Data("not a drawing".utf8).write(to: file)

        let loaded = try await store.load(book.id)
        #expect(loaded.unreadableDrawings == [damaged])
        #expect(loaded.cel(at: address).isEmpty)
        #expect(!loaded.visibleCels(on: loaded.pages[1]).isEmpty)
        let drawn = try #require(loaded.after(.draw(PKDrawing(strokes: [.line()]), address))).book
        try await store.save(drawn)
        #expect(files.fileExists(atPath: file.path))
        let again = try await store.load(book.id)
        #expect(again.cel(at: address).drawing.strokes.count == 1)
        #expect(again.unreadableDrawings == [damaged])
    }

    @Test func aBookFromANewerAppDoesNotOpen() async throws {
        let book = Book.drawn(pages: 1)
        try await store.save(book)
        let file = root.appending(path: "\(book.id)/book.json")
        try Data(#"{"version": 99}"#.utf8).write(to: file)
        await #expect(throws: BookStoreError.needsUpdate) { try await self.store.load(book.id) }
        #expect(await store.books().first?.state == .needsUpdate)
        try Data("{".utf8).write(to: file)
        await #expect(throws: BookStoreError.damaged) { try await self.store.load(book.id) }
        #expect(await store.books().first?.state == .damaged)
    }

    @Test func theShelfRenamesCopiesAndDeletes() async throws {
        var old = Book.drawn(pages: 1)
        old.title = "Old"
        old.editedAt = .now.addingTimeInterval(-100)
        var new = Book.drawn(pages: 2)
        new.title = "New"
        try await store.save(old)
        try await store.save(new)
        #expect(await store.books().map(\.title) == ["New", "Old"])

        try await store.rename(old.id, to: "Dog")
        try await store.duplicate(old.id)
        let books = await store.books()
        #expect(books.map(\.title) == ["Dog copy", "New", "Dog"])
        #expect(try await store.load(books[0].id).pages.map(\.id) == old.pages.map(\.id))
        #expect(await store.cover(of: books[0].id).count == 1)

        try await store.delete(old.id)
        #expect(await store.books().map(\.title) == ["Dog copy", "New"])
        #expect(try await store.load(books[0].id).isBlank == false)
    }
}
