import PencilKit
import UIKit
@testable import drawd

extension UIView {
    func firstSubview<T: UIView>(of type: T.Type) -> T? {
        if let match = self as? T { return match }
        for subview in subviews {
            if let match = subview.firstSubview(of: type) { return match }
        }
        return nil
    }
}

nonisolated extension PKStroke {
    /// A short straight stroke, for tests.
    static func line(from start: CGPoint = CGPoint(x: 100, y: 100),
                     to end: CGPoint = CGPoint(x: 200, y: 200),
                     color: UIColor = .black) -> PKStroke {
        let points = (0...4).map { step in
            let t = CGFloat(step) / 4
            return PKStrokePoint(
                location: CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t),
                timeOffset: TimeInterval(t), size: CGSize(width: 6, height: 6), opacity: 1,
                force: 1, azimuth: 0, altitude: .pi / 2)
        }
        return PKStroke(ink: PKInk(.pen, color: color),
                        path: PKStrokePath(controlPoints: points, creationDate: Date(timeIntervalSince1970: 0)))
    }
}

/// Books in memory.
actor MemoryBookStore: BookStoring {
    private(set) var saved: [Book] = []
    private(set) var deleted: [Book.ID] = []
    private var isFull = false
    /// Every save that runs, when saves are slow.
    private var running: [CheckedContinuation<Void, Never>] = []
    private var isSlow = false

    func fill(_ isFull: Bool) { self.isFull = isFull }
    func slowDown() { isSlow = true }
    var isSaving: Bool { !running.isEmpty }
    func finishSaves() {
        isSlow = false
        running.forEach { $0.resume() }
        running = []
    }
    func books() -> [BookSummary] { [] }
    func cover(of id: Book.ID) -> [Cel] { [] }
    func load(_ id: Book.ID) throws -> Book {
        guard let book = saved.last(where: { $0.id == id }) else { throw BookStoreError.damaged }
        return book
    }
    func save(_ book: Book) async throws {
        if isSlow { await withCheckedContinuation { running.append($0) } }
        if isFull { throw CocoaError(.fileWriteOutOfSpace) }
        saved.append(book)
    }
    func rename(_ id: Book.ID, to title: String) {}
    func duplicate(_ id: Book.ID) {}
    func delete(_ id: Book.ID) { deleted.append(id) }
}

/// A ticker that a test moves by hand.
final class ManualTicker: PlaybackTicking {
    private(set) var onTick: ((TimeInterval) -> Void)?
    func start(_ onTick: @escaping (TimeInterval) -> Void) { self.onTick = onTick }
    func stop() { onTick = nil }
}

extension EditorViewModel {
    static func test(_ book: Book = Book(), books: MemoryBookStore = MemoryBookStore(),
                     ticker: ManualTicker = ManualTicker(), onClose: @escaping () -> Void = {}) -> EditorViewModel {
        EditorViewModel(book: book, services: AppServices(preferences: MemoryPreferenceStore(), books: books,
                                                          makeTicker: { ticker }), onClose: onClose)
    }
}
