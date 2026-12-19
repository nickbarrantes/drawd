import Foundation
import PencilKit

/// A book on the shelf.
nonisolated struct BookSummary: Identifiable, Equatable, Sendable {
    enum State: Sendable { case ready, needsUpdate, damaged }

    let id: UUID
    var title: String
    var shape = PageShape.wide
    var editedAt = Date.distantPast
    var state = State.ready
}

nonisolated enum BookStoreError: Error, Equatable {
    case needsUpdate
    case damaged
}

/// The books on this device.
nonisolated protocol BookStoring: Sendable {
    /// Newest edit first.
    func books() async -> [BookSummary]
    /// The drawings that show on the first page, bottom first.
    func cover(of id: Book.ID) async -> [Cel]
    func load(_ id: Book.ID) async throws -> Book
    func save(_ book: Book) async throws
    func rename(_ id: Book.ID, to title: String) async throws
    func duplicate(_ id: Book.ID) async throws
    func delete(_ id: Book.ID) async throws
}

/// Each book is a folder: `book.json`, and one file for each drawing. A drawing file never
/// changes once it is written. A save that stops at any point leaves a whole book: the old one
/// or the new one.
actor BookStore: BookStoring {
    private let root: URL
    private let files = FileManager.default

    init(root: URL = URL.applicationSupportDirectory.appending(path: "Books")) {
        self.root = root
    }

    // MARK: The shelf

    func books() -> [BookSummary] {
        let folders = (try? files.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        return folders.compactMap { UUID(uuidString: $0.lastPathComponent) }
            .map(summary)
            .sorted { $0.editedAt > $1.editedAt }
    }

    private func summary(_ id: UUID) -> BookSummary {
        do {
            let file = try readFile(id)
            return BookSummary(id: id, title: file.title, shape: file.shape, editedAt: file.editedAt)
        } catch {
            return BookSummary(id: id, title: "", state: error as? BookStoreError == .needsUpdate ? .needsUpdate : .damaged)
        }
    }

    func cover(of id: Book.ID) -> [Cel] {
        guard let file = try? readFile(id), let page = file.pages.first else { return [] }
        return file.layers.filter(\.isVisible).compactMap { layer in
            guard let revision = layer.background ?? page.drawings[layer.id.uuidString] else { return nil }
            return try? readDrawing(revision, of: id)
        }
    }

    func rename(_ id: Book.ID, to title: String) throws {
        var file = try readFile(id)
        file.title = title
        try write(file)
    }

    func duplicate(_ id: Book.ID) throws {
        var file = try readFile(id)
        file.id = UUID()
        file.title = String(localized: "\(file.title) copy")
        file.editedAt = .now
        // The folder gets its real name last, so half a copy is never a book.
        let half = root.appending(path: "copy-\(file.id.uuidString)")
        do {
            try files.copyItem(at: folder(id), to: half)
            try JSONEncoder().encode(file).write(to: half.appending(path: "book.json"), options: .atomic)
            try files.moveItem(at: half, to: folder(file.id))
        } catch {
            try? files.removeItem(at: half)
            throw error
        }
    }

    func delete(_ id: Book.ID) throws {
        guard files.fileExists(atPath: folder(id).path) else { return }
        try files.removeItem(at: folder(id))
    }

    // MARK: One book

    func load(_ id: Book.ID) throws -> Book {
        let file = try readFile(id)
        var unreadable = Set(file.unreadableDrawings)
        var cels: [UUID: Cel] = [:]
        for revision in file.layers.compactMap(\.background) + file.pages.flatMap(\.drawings.values) {
            if let cel = try? readDrawing(revision, of: id) { cels[revision] = cel } else { unreadable.insert(revision) }
        }
        let layers = file.layers.map { layer in
            Layer(id: layer.id, name: layer.name, isVisible: layer.isVisible,
                  kind: layer.isBackground ? .background(layer.background.flatMap { cels[$0] } ?? .empty) : .drawing)
        }
        let pages = file.pages.map { page in
            var new = Page(id: page.id, hold: min(max(page.hold, BookEditing.holds.lowerBound), BookEditing.holds.upperBound))
            for (key, revision) in page.drawings {
                if let layer = UUID(uuidString: key) { new.cels[layer] = cels[revision] }
            }
            return new
        }
        guard !pages.isEmpty, layers.contains(where: { !$0.isBackground }) else { throw BookStoreError.damaged }

        var book = Book(id: id, title: file.title, shape: file.shape, layers: layers, pages: pages, createdAt: file.createdAt)
        book.speed = BookSpeed(rawValue: file.beatsPerSecond) ?? .normal
        book.editedAt = file.editedAt
        book.unreadableDrawings = unreadable
        return book
    }

    func save(_ book: Book) throws {
        try writeDrawings(of: book)
        try write(BookFile(book))
        removeUnusedDrawings(of: book)
    }

    /// Step 1. Writes the drawings that are not on disk. After an undo, that can be an old one
    /// whose file is already gone.
    func writeDrawings(of book: Book) throws {
        let folder = drawings(book.id)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        let known = Set(try files.contentsOfDirectory(atPath: folder.path))
        for cel in book.allCels where !known.contains(Self.name(cel.revision)) {
            try cel.drawing.dataRepresentation().write(to: folder.appending(path: Self.name(cel.revision)), options: .atomic)
        }
    }

    /// Step 2. Replaces `book.json` in one move.
    private func write(_ file: BookFile) throws {
        try JSONEncoder().encode(file).write(to: folder(file.id).appending(path: "book.json"), options: .atomic)
    }

    /// Step 3. A file that stays by mistake does no harm, so an error here is not one.
    private func removeUnusedDrawings(of book: Book) {
        let used = Set(book.allCels.map(\.revision)).union(book.unreadableDrawings).map(Self.name)
        let folder = drawings(book.id)
        for name in Set((try? files.contentsOfDirectory(atPath: folder.path)) ?? []).subtracting(used) {
            try? files.removeItem(at: folder.appending(path: name))
        }
    }

    // MARK: Files

    private func folder(_ id: UUID) -> URL { root.appending(path: id.uuidString) }
    private func drawings(_ id: UUID) -> URL { folder(id).appending(path: "drawings") }
    private static func name(_ revision: UUID) -> String { "\(revision.uuidString).drawing" }

    private func readDrawing(_ revision: UUID, of id: UUID) throws -> Cel {
        let data = try Data(contentsOf: drawings(id).appending(path: Self.name(revision)))
        return Cel(revision: revision, drawing: try PKDrawing(data: data))
    }

    private func readFile(_ id: UUID) throws -> BookFile {
        struct Version: Decodable { var version: Int }
        guard let data = try? Data(contentsOf: folder(id).appending(path: "book.json")),
              let version = try? JSONDecoder().decode(Version.self, from: data) else { throw BookStoreError.damaged }
        guard version.version <= BookFile.currentVersion else { throw BookStoreError.needsUpdate }
        guard let file = try? JSONDecoder().decode(BookFile.self, from: data) else { throw BookStoreError.damaged }
        return file
    }
}

private nonisolated extension Book {
    /// Every drawing that has a file.
    var allCels: [Cel] {
        let backgrounds = layers.compactMap { if case .background(let cel) = $0.kind { cel } else { nil } }
        return (backgrounds + pages.flatMap(\.cels.values)).filter { $0 != .empty }
    }
}

/// `book.json`. Everything in a book except the strokes.
private nonisolated struct BookFile: Codable {
    static let currentVersion = 1

    struct LayerEntry: Codable {
        var id: UUID
        var name: String
        var isVisible: Bool
        var isBackground: Bool
        var background: UUID?
    }

    struct PageEntry: Codable {
        var id: UUID
        var hold: Int
        /// The drawing file for each layer.
        var drawings: [String: UUID]
    }

    var version = Self.currentVersion
    var id: UUID
    var title: String
    var shape: PageShape
    var beatsPerSecond: Int
    var layers: [LayerEntry]
    var pages: [PageEntry]
    var createdAt: Date
    var editedAt: Date
    var unreadableDrawings: [UUID]

    init(_ book: Book) {
        id = book.id
        title = book.title
        shape = book.shape
        beatsPerSecond = book.speed.beatsPerSecond
        layers = book.layers.map { layer in
            var entry = LayerEntry(id: layer.id, name: layer.name, isVisible: layer.isVisible, isBackground: layer.isBackground)
            if case .background(let cel) = layer.kind, cel != .empty { entry.background = cel.revision }
            return entry
        }
        pages = book.pages.map { page in
            PageEntry(id: page.id, hold: page.hold, drawings: Dictionary(uniqueKeysWithValues:
                page.cels.filter { $0.value != .empty }.map { ($0.key.uuidString, $0.value.revision) }))
        }
        createdAt = book.createdAt
        editedAt = book.editedAt
        unreadableDrawings = Array(book.unreadableDrawings)
    }
}
