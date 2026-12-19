import CoreGraphics
import Foundation
import Observation

/// Every book, and the one that is open.
@Observable
final class ShelfViewModel {
    enum Problem: Identifiable {
        case needsUpdate, damaged, notDone

        var id: Self { self }
    }

    private(set) var books: [BookSummary] = []
    private(set) var editor: EditorViewModel?
    /// False until the app knows whether to open the shelf or a book.
    private(set) var isReady = false
    var problem: Problem?

    @ObservationIgnored private let services: AppServices

    init(services: AppServices) {
        self.services = services
    }

    /// The first launch opens a new book. Later ones open the shelf.
    func start() async {
        guard !isReady else { return }
        await services.exporter.removeOldFiles()
        await refresh()
        if books.isEmpty, services.preferences.preferences.hasOpenedABook != true { addBook() }
        isReady = true
    }

    func refresh() async {
        books = await services.books.books()
    }

    func addBook(shape: PageShape = .wide) {
        let title = Date.now.formatted(.dateTime.month(.abbreviated).day().hour().minute())
        open(Book(title: title, shape: shape), isOnDisk: false)
    }

    func open(_ summary: BookSummary) async {
        guard editor == nil else { return }
        switch summary.state {
        case .needsUpdate: problem = .needsUpdate
        case .damaged: problem = .damaged
        case .ready:
            do {
                let book = try await services.books.load(summary.id)
                if editor == nil { open(book, isOnDisk: true) }
            } catch {
                problem = error as? BookStoreError == .needsUpdate ? .needsUpdate : .damaged
            }
        }
    }

    private func open(_ book: Book, isOnDisk: Bool) {
        services.preferences.preferences.hasOpenedABook = true
        editor = EditorViewModel(book: book, isOnDisk: isOnDisk, services: services) { [weak self] in
            Task {
                await self?.refresh()
                self?.editor = nil
            }
        }
    }

    func rename(_ id: Book.ID, to title: String) async {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        await change { try await self.services.books.rename(id, to: title) }
    }

    func duplicate(_ id: Book.ID) async {
        await change { try await self.services.books.duplicate(id) }
    }

    func delete(_ id: Book.ID) async {
        await change { try await self.services.books.delete(id) }
    }

    private func change(_ work: () async throws -> Void) async {
        do { try await work() } catch { problem = .notDone }
        await refresh()
    }

    func cover(of book: BookSummary, size: CGSize) async -> CGImage? {
        let cels = await services.books.cover(of: book.id)
        return await services.renderer.picture(of: cels, page: book.shape.size, size: size, cached: true)
    }
}
