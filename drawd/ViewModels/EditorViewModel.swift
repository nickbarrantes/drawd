import Foundation
import Observation
import PencilKit

/// The live canvas, as the view model sees it.
protocol LiveCanvas: AnyObject {
    /// False while a stroke is not finished, or can still be reported.
    var isSettled: Bool { get }
    func settle() async
}

/// The open book.
@Observable
final class EditorViewModel {
    let tools: ToolsViewModel
    let playback: PlaybackViewModel
    let share: ShareViewModel
    let renderer: any PageRendering

    private(set) var book: Book
    private(set) var place: BookPlace
    private(set) var selectedStrokes: Set<UUID> = []
    private(set) var history = UndoHistory()
    /// The last save did not work. The next change tries again.
    private(set) var isSaveFailing = false
    /// The book could not be saved, so it did not close.
    var isCloseBlocked = false

    @ObservationIgnored weak var canvas: (any LiveCanvas)?
    @ObservationIgnored private var isOnDisk: Bool
    @ObservationIgnored private let books: any BookStoring
    @ObservationIgnored private let background: any BackgroundTime
    @ObservationIgnored private let onClose: () -> Void
    @ObservationIgnored private var waiting: [() -> Void] = []
    @ObservationIgnored private var isRunning = false
    @ObservationIgnored private var recoloredStrokes: Set<UUID> = []
    @ObservationIgnored private var saveTiming = SaveTiming()
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private var running: Task<Void, Never>?
    @ObservationIgnored private var isClosing = false

    /// - Parameter isOnDisk: false for a book that was made now.
    init(book: Book, isOnDisk: Bool = false, services: AppServices, onClose: @escaping () -> Void = {}) {
        self.book = book
        self.isOnDisk = isOnDisk
        place = book.firstPlace
        tools = ToolsViewModel(store: services.preferences)
        playback = PlaybackViewModel(ticker: services.makeTicker())
        share = ShareViewModel(exporter: services.exporter)
        renderer = services.renderer
        books = services.books
        background = services.background
        self.onClose = onClose
    }

    // MARK: What shows

    var address: CelAddress { book.address(of: place) }
    var cel: Cel { book.cel(at: address) }
    var stack: PageStack { PageStack.make(book, at: place, onionSkin: tools.isOnionSkinOn && !playback.isPlaying) }
    var layer: Layer? { book.layer(place.layerID) }
    var pageNumber: Int { (book.pageIndex(place.pageID) ?? 0) + 1 }
    /// What Next does now.
    var nextFlip: PageFlipping.Flip { PageFlipping.next(in: book, from: place.pageID) }

    /// The drawing of a layer on the open page.
    func cel(on layer: Layer) -> Cel {
        book.cel(at: book.address(of: BookPlace(pageID: place.pageID, layerID: layer.id)))
    }

    // MARK: Order

    /// Runs an action after every stroke is in the book. Actions run in the order they came.
    private func perform(_ action: @escaping () -> Void) {
        playback.stop()
        if waiting.isEmpty, !isRunning, canvas?.isSettled ?? true {
            action()
            return
        }
        waiting.append(action)
        guard !isRunning else { return }
        isRunning = true
        Task {
            while !waiting.isEmpty {
                await canvas?.settle()
                waiting.removeFirst()()
            }
            isRunning = false
        }
    }

    // MARK: Changes

    func edit(_ edit: BookEdit) {
        perform { self.apply(edit) }
    }

    private func apply(_ edit: BookEdit, joining: Bool = false) {
        guard let (book, place) = BookEditing.apply(edit, to: book, at: place) else { return }
        let before = UndoHistory.Moment(book: self.book, place: self.place)
        history.record(before: before, after: .init(book: book, place: place), joining: joining)
        self.book = book
        show(place)
        changed()
    }

    /// Takes a finished change to a drawing. Returns the new revision of that drawing. The ink
    /// can be for a page that no longer shows, so this does not go to another page.
    func inkChanged(_ drawing: PKDrawing, at address: CelAddress) -> UUID? {
        let inkPlace = BookPlace(pageID: address.pageID ?? place.pageID, layerID: address.layerID)
        guard let result = BookEditing.apply(.draw(drawing, address), to: book, at: inkPlace) else { return nil }
        history.record(before: .init(book: book, place: inkPlace), after: .init(book: result.book, place: inkPlace))
        book = result.book
        changed()
        return book.cel(at: address).revision
    }

    func undo() {
        perform { self.restore(self.history.undo()) }
    }

    func redo() {
        perform { self.restore(self.history.redo()) }
    }

    private func restore(_ moment: UndoHistory.Moment?) {
        guard let moment else { return }
        book = moment.book
        show(moment.place)
        selectedStrokes = []
        changed()
    }

    // MARK: Pages and layers

    func next() {
        perform {
            switch self.nextFlip {
            case .go(let id): self.show(page: id)
            case .addPage: self.apply(.addPage(after: self.place.pageID))
            case .stay: break
            }
        }
    }

    func previous() {
        perform {
            if case .go(let id) = PageFlipping.previous(in: self.book, from: self.place.pageID) { self.show(page: id) }
        }
    }

    func go(to page: Page.ID) {
        perform { self.show(page: page) }
    }

    func select(layer id: Layer.ID) {
        perform {
            guard self.book.layer(id) != nil else { return }
            self.show(BookPlace(pageID: self.place.pageID, layerID: id))
        }
    }

    private func show(page id: Page.ID) {
        guard book.pageIndex(id) != nil else { return }
        show(BookPlace(pageID: id, layerID: place.layerID))
    }

    private func show(_ place: BookPlace) {
        guard place != self.place else { return }
        self.place = place
        selectedStrokes = []
    }

    // MARK: Ink

    func selectionChanged(_ strokes: Set<UUID>) {
        guard strokes != selectedStrokes else { return }
        selectedStrokes = strokes
    }

    /// Sets the color of the next stroke, and of the strokes that are selected now.
    func pick(_ color: InkColor) {
        tools.select(color)
        guard !selectedStrokes.isEmpty else { return }
        perform {
            let result = StrokeRecoloring.recolor(self.cel.drawing, strokes: self.selectedStrokes, to: color.uiColor)
            // A drag in the color picker gives many colors, and is one change.
            let isSameRun = self.selectedStrokes == self.recoloredStrokes
            self.apply(.draw(result.drawing, self.address), joining: isSameRun)
            self.selectedStrokes = result.strokes
            self.recoloredStrokes = result.strokes
        }
    }

    // MARK: Playback and share

    func togglePlayback() {
        guard !playback.isPlaying else { return playback.stop() }
        perform { self.playback.play(self.book, from: self.pageNumber - 1) }
    }

    func share(as format: ExportFormat) {
        perform { self.share.share(self.book, as: format) }
    }

    // MARK: Saving

    private func changed() {
        book.editedAt = .now
        saveTiming.changed(at: ProcessInfo.processInfo.systemUptime)
        saveTask?.cancel()
        saveTask = Task {
            let wait = (saveTiming.due ?? 0) - ProcessInfo.processInfo.systemUptime
            try? await Task.sleep(for: .seconds(max(wait, 0)))
            if !Task.isCancelled { await save() }
        }
    }

    /// Saves run one after the other. So an old book never replaces a newer one, and the last
    /// save knows if the one before it did not work.
    private func save() async {
        let last = running
        let save = Task {
            await last?.value
            await write()
        }
        running = save
        await save.value
    }

    /// An empty book is not worth a file.
    private func write() async {
        guard saveTiming.due != nil, !(book.isBlank && !isOnDisk) else { return }
        saveTiming.saved()
        do {
            try await books.save(book)
            isOnDisk = true
            isSaveFailing = false
        } catch {
            isSaveFailing = true
            saveTiming.changed(at: ProcessInfo.processInfo.systemUptime)
        }
    }

    /// Saves now, with more time from the system.
    func leaveForeground() {
        background.finish { [self] in
            await canvas?.settle()
            saveTask?.cancel()
            await save()
        }
    }

    /// Saves and closes. A book that cannot be saved stays open.
    func close() {
        guard !isClosing else { return }
        isClosing = true
        perform {
            Task {
                self.saveTask?.cancel()
                if self.book.isBlank {
                    try? await self.books.delete(self.book.id)
                } else {
                    await self.save()
                    guard !self.isSaveFailing else {
                        self.isClosing = false
                        self.isCloseBlocked = true
                        return
                    }
                }
                self.onClose()
            }
        }
    }

    func closeWithoutSaving() {
        saveTask?.cancel()
        onClose()
    }
}
