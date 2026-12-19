import Observation
import PencilKit

/// Plays a book in a loop.
@Observable
final class PlaybackViewModel {
    struct Film {
        var page: Int
        var drawing: PKDrawing
    }

    /// The page on show. Nil when the book does not play.
    private(set) var film: Film?
    @ObservationIgnored private let ticker: any PlaybackTicking
    @ObservationIgnored private var drawings: [Int: PKDrawing] = [:]

    init(ticker: any PlaybackTicking) {
        self.ticker = ticker
    }

    var isPlaying: Bool { film != nil }

    func play(_ book: Book, from page: Int) {
        let clock = PlaybackClock(holds: book.pages.map(\.hold), beatsPerSecond: book.speed.beatsPerSecond, start: page)
        drawings = [:]
        show(page, of: book)
        ticker.start { [weak self] elapsed in
            self?.show(clock.page(at: elapsed), of: book)
        }
    }

    func stop() {
        guard isPlaying else { return }
        ticker.stop()
        film = nil
        drawings = [:]
    }

    private func show(_ page: Int, of book: Book) {
        guard film?.page != page else { return }
        let drawing = drawings[page] ?? book.visibleCels(on: book.pages[page]).merged
        drawings[page] = drawing
        film = Film(page: page, drawing: drawing)
    }
}
