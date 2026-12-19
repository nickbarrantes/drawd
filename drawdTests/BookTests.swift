import Foundation
import PencilKit
import Testing
@testable import drawd

nonisolated extension Book {
    /// A book with ink on every page.
    static func drawn(pages count: Int) -> Book {
        var book = Book()
        let layer = book.layers[0].id
        book.pages = (0..<count).map { _ in Page(cels: [layer: Cel(drawing: PKDrawing(strokes: [.line()]))]) }
        return book
    }

    func after(_ edit: BookEdit) -> (book: Book, place: BookPlace)? {
        BookEditing.apply(edit, to: self, at: firstPlace)
    }
}

nonisolated struct BookEditingTests {
    let book = Book.drawn(pages: 3)
    var ids: [UUID] { book.pages.map(\.id) }

    @Test func inkGoesToItsOwnPageAndShowsIt() throws {
        let address = CelAddress(pageID: ids[2], layerID: book.layers[0].id)
        let result = try #require(book.after(.draw(PKDrawing(strokes: [.line(), .line()]), address)))
        #expect(result.book.pages.map { $0.cels.values.first?.drawing.strokes.count } == [1, 1, 2])
        #expect(result.place.pageID == ids[2])
        #expect(result.book.pages[0].cels.values.first == book.pages[0].cels.values.first)
    }

    @Test func inkForAPageThatIsGoneChangesNothing() {
        #expect(book.after(.draw(PKDrawing(), CelAddress(pageID: UUID(), layerID: book.layers[0].id))) == nil)
        #expect(book.after(.draw(PKDrawing(), CelAddress(pageID: ids[0], layerID: UUID()))) == nil)
    }

    @Test func aNewPageIsEmptyAndShows() throws {
        let result = try #require(book.after(.addPage(after: ids[0])))
        #expect(result.book.pages.count == 4)
        #expect(result.book.isEmpty(result.book.pages[1]))
        #expect(result.place.pageID == result.book.pages[1].id)
    }

    @Test func aDuplicateHasTheSameInkAndHold() throws {
        var book = book
        book.pages[1].hold = 4
        let result = try #require(book.after(.duplicatePage(ids[1])))
        #expect(result.book.pages[2].id != ids[1])
        #expect(result.book.pages[2].hold == 4)
        #expect(result.book.pages[2].cels == book.pages[1].cels)
        #expect(result.place.pageID == result.book.pages[2].id)
    }

    @Test func aDeleteShowsTheNextPageOrTheOneBefore() throws {
        let first = try #require(book.after(.deletePage(ids[0])))
        #expect(first.place.pageID == ids[1])
        let atEnd = BookPlace(pageID: ids[2], layerID: book.layers[0].id)
        let last = try #require(BookEditing.apply(.deletePage(ids[2]), to: book, at: atEnd))
        #expect(last.place.pageID == ids[1])
        let other = try #require(book.after(.deletePage(ids[2])))
        #expect(other.place.pageID == ids[0], "the open page stays open")
        #expect(Book().after(.deletePage(UUID())) == nil)
        #expect(Book.drawn(pages: 1).after(.deletePage(UUID())) == nil)
    }

    @Test func theOnlyPageStays() {
        let book = Book()
        #expect(book.after(.deletePage(book.pages[0].id)) == nil)
    }

    @Test func pagesMove() {
        #expect(book.after(.movePage(ids[0], before: nil))?.book.pages.map(\.id) == [ids[1], ids[2], ids[0]])
        #expect(book.after(.movePage(ids[2], before: ids[0]))?.book.pages.map(\.id) == [ids[2], ids[0], ids[1]])
        #expect(book.after(.movePage(ids[0], before: ids[2]))?.book.pages.map(\.id) == [ids[1], ids[0], ids[2]])
        #expect(book.after(.movePage(ids[0], before: ids[1])) == nil, "it is already there")
        #expect(book.after(.movePage(ids[2], before: nil)) == nil)
    }

    @Test func aHoldIsOneToTwelveBeats() {
        #expect(book.after(.setHold(ids[1], 12))?.book.pages[1].hold == 12)
        for hold in [0, 13, 1] { #expect(book.after(.setHold(ids[1], hold)) == nil) }
    }

    @Test func aBookHasAtMost720Pages() {
        let almost = Book.drawn(pages: 719)
        let full = Book.drawn(pages: 720)
        #expect(almost.after(.addPage(after: almost.pages[0].id))?.book.pages.count == 720)
        #expect(full.after(.addPage(after: full.pages[0].id)) == nil)
        #expect(full.after(.duplicatePage(full.pages[0].id)) == nil)
    }

    @Test func newLayersGoAboveTheOpenOneOrToTheBottom() throws {
        let base = book.layers[0].id
        let drawing = try #require(book.after(.addDrawingLayer(above: base)))
        #expect(drawing.book.layers.map(\.name) == ["Layer 1", "Layer 2"])
        #expect(drawing.place.layerID == drawing.book.layers[1].id)
        let background = try #require(drawing.book.after(.addBackgroundLayer))
        #expect(background.book.layers.map(\.name) == ["Background 1", "Layer 1", "Layer 2"])
        #expect(background.book.layers[0].isBackground)
        #expect(background.place.layerID == background.book.layers[0].id)
    }

    @Test func aBookHasAtMostFiveLayers() throws {
        var book = book
        for _ in 0..<4 { book = try #require(book.after(.addBackgroundLayer)).book }
        #expect(book.layers.count == 5)
        #expect(book.after(.addBackgroundLayer) == nil)
        #expect(book.after(.addDrawingLayer(above: book.layers[4].id)) == nil)
    }

    @Test func theLastDrawingLayerStays() throws {
        let withBackground = try #require(book.after(.addBackgroundLayer))
        #expect(withBackground.book.after(.deleteLayer(book.layers[0].id)) == nil)
        let deleted = try #require(BookEditing.apply(.deleteLayer(withBackground.book.layers[0].id),
                                                     to: withBackground.book, at: withBackground.place))
        #expect(deleted.book.layers.map(\.id) == [book.layers[0].id])
        #expect(deleted.place.layerID == book.layers[0].id)
    }

    @Test func aDeletedLayerTakesItsInk() throws {
        let two = try #require(book.after(.addDrawingLayer(above: book.layers[0].id))).book
        let result = try #require(two.after(.deleteLayer(book.layers[0].id)))
        #expect(result.book.isBlank)
        #expect(!two.isBlank)
    }

    @Test func layersMoveHideAndGetNames() throws {
        let two = try #require(book.after(.addDrawingLayer(above: book.layers[0].id))).book
        let (low, high) = (two.layers[0].id, two.layers[1].id)
        #expect(two.after(.moveLayer(low, below: nil))?.book.layers.map(\.id) == [high, low])
        #expect(two.after(.moveLayer(high, below: low))?.book.layers.map(\.id) == [high, low])
        #expect(two.after(.moveLayer(high, below: nil)) == nil)
        #expect(two.after(.showLayer(low, false))?.book.layers[0].isVisible == false)
        #expect(two.after(.renameLayer(low, " Hair "))?.book.layers[0].name == "Hair")
        #expect(two.after(.renameLayer(low, "  ")) == nil)
    }

    @Test func aBackgroundHasOneDrawingForAllPages() throws {
        let (withBackground, place) = try #require(book.after(.addBackgroundLayer))
        let address = withBackground.address(of: place)
        #expect(address.pageID == nil)
        let drawn = try #require(withBackground.after(.draw(PKDrawing(strokes: [.line()]), address))).book
        for page in drawn.pages { #expect(drawn.visibleCels(on: page).count == 2) }
        #expect(drawn.isEmpty(Page()), "a background does not fill a page")
    }
}

nonisolated struct PageFlippingTests {
    @Test func nextGoesForwardThenAddsOnePage() {
        var book = Book.drawn(pages: 2)
        #expect(PageFlipping.next(in: book, from: book.pages[0].id) == .go(book.pages[1].id))
        #expect(PageFlipping.next(in: book, from: book.pages[1].id) == .addPage)
        book.pages.append(Page())
        #expect(PageFlipping.next(in: book, from: book.pages[2].id) == .stay, "the last page is empty")
        #expect(PageFlipping.isNextEnabled(in: book, from: book.pages[2].id))
        #expect(PageFlipping.next(in: book, from: UUID()) == .stay)
    }

    @Test func previousStopsAtTheFirstPage() {
        let book = Book.drawn(pages: 2)
        #expect(PageFlipping.previous(in: book, from: book.pages[1].id) == .go(book.pages[0].id))
        #expect(PageFlipping.previous(in: book, from: book.pages[0].id) == .stay)
    }

    @Test func aFullBookGetsNoMorePages() {
        let book = Book.drawn(pages: 720)
        #expect(PageFlipping.next(in: book, from: book.pages[719].id) == .stay)
        #expect(!PageFlipping.isNextEnabled(in: book, from: book.pages[719].id))
        #expect(PageFlipping.isNextEnabled(in: book, from: book.pages[718].id))
    }

    @Test func thePageNearestTheMiddleOfTheStripIsOpen() {
        func index(_ offset: CGFloat) -> Int { StripPosition.index(offset: offset, step: 88, count: 3) }
        #expect([0, 43, 45, 88, 176].map(index) == [0, 0, 1, 1, 2])
        #expect([-60, 400].map(index) == [0, 2], "the strip bounces at its ends")
    }

    @Test func aSwipeFlipsOnlyWhenNoPencilOrPalmIsNear() {
        #expect(!InputPolicy.swipeFlips(fingersDraw: true, sincePencil: nil))
        #expect(InputPolicy.swipeFlips(fingersDraw: false, sincePencil: nil))
        #expect(!InputPolicy.swipeFlips(fingersDraw: false, sincePencil: 0))
        #expect(!InputPolicy.swipeFlips(fingersDraw: false, sincePencil: 0.4))
        #expect(InputPolicy.swipeFlips(fingersDraw: false, sincePencil: 0.6))
    }
}

nonisolated struct UndoHistoryTests {
    private func moment(_ pages: Int) -> UndoHistory.Moment {
        let book = Book.drawn(pages: pages)
        return .init(book: book, place: book.firstPlace)
    }

    @Test func undoAndRedoGoToThePlaceOfTheChange() throws {
        let book = Book.drawn(pages: 1)
        let added = try #require(book.after(.addPage(after: book.pages[0].id)))
        var history = UndoHistory()
        history.record(before: .init(book: book, place: book.firstPlace), after: .init(book: added.book, place: added.place))
        let undo = history.undo()
        let undone = try #require(undo)
        #expect(undone.book.pages.count == 1)
        #expect(undone.place == book.firstPlace)
        #expect(!history.canUndo)
        let redo = history.redo()
        let redone = try #require(redo)
        #expect(redone.book.pages.count == 2)
        #expect(redone.place == added.place)
        #expect(!history.canRedo)
    }

    @Test func itKeeps100StepsAndANewChangeEndsRedo() {
        var history = UndoHistory()
        for count in 1...101 { history.record(before: moment(count), after: moment(count + 1)) }
        var steps = 0
        var last = 0
        while let step = history.undo() { steps += 1; last = step.book.pages.count }
        #expect(steps == 100)
        #expect(last == 2, "the oldest step is gone")
        #expect(history.canRedo)
        history.record(before: moment(1), after: moment(2))
        #expect(!history.canRedo)
    }

    @Test func joinedChangesAreOneStep() {
        var history = UndoHistory()
        history.record(before: moment(1), after: moment(2), joining: true)
        history.record(before: moment(2), after: moment(3), joining: true)
        #expect(history.undo()?.book.pages.count == 1)
        #expect(!history.canUndo)
        #expect(history.redo()?.book.pages.count == 3)
    }
}

nonisolated struct PageStackTests {
    /// Background, then a lower and an upper drawing layer, with ink on all three pages.
    let book: Book
    let (background, lower, upper): (Layer, Layer, Layer)

    init() {
        background = Layer(name: "B", kind: .background(Cel(drawing: PKDrawing(strokes: [.line()]))))
        lower = Layer(name: "1")
        upper = Layer(name: "2")
        func ink() -> Cel { Cel(drawing: PKDrawing(strokes: [.line()])) }
        book = Book(layers: [background, lower, upper],
                    pages: (0..<3).map { [lower, upper] _ in Page(cels: [lower.id: ink(), upper.id: ink()]) })
    }

    private func stack(page: Int, layer: Layer, onion: Bool = true, in other: Book? = nil) -> PageStack {
        let book = other ?? book
        return PageStack.make(book, at: BookPlace(pageID: book.pages[page].id, layerID: layer.id), onionSkin: onion)
    }

    @Test func everyOtherLayerIsOnItsSideOfTheInk() {
        let middle = stack(page: 1, layer: upper)
        #expect(middle.under.count == 1)
        #expect(middle.below == [book.pages[1].cels[lower.id]!])
        #expect(middle.above.isEmpty)
        #expect(stack(page: 1, layer: lower).above == [book.pages[1].cels[upper.id]!])
    }

    @Test func theOnionSkinShowsBothSidesAndDoesNotWrap() {
        #expect(stack(page: 1, layer: upper).pageBefore.count == 2)
        #expect(stack(page: 1, layer: upper).pageAfter.count == 2)
        #expect(stack(page: 0, layer: upper).pageBefore.isEmpty)
        #expect(stack(page: 2, layer: upper).pageAfter.isEmpty)
        #expect(stack(page: 1, layer: upper, onion: false).onionSkin == nil)
        #expect(stack(page: 1, layer: background).onionSkin == nil, "a background is the same on all pages")
        #expect(stack(page: 1, layer: upper).onionSkin?.strokes.count == 4)
    }

    @Test func aHiddenLayerShowsNowhere() {
        var book = book
        book.layers[1].isVisible = false
        let result = stack(page: 1, layer: upper, in: book)
        #expect(result.below.isEmpty)
        #expect(result.pageBefore.count == 1)
        #expect(!stack(page: 1, layer: lower, in: book).isInkVisible)
        #expect(book.visibleCels(on: book.pages[0]).count == 2)
    }
}

nonisolated struct TimingTests {
    @Test func playbackFollowsTheHoldsAndLoops() {
        let clock = PlaybackClock(holds: [1, 3, 1], beatsPerSecond: 10, start: 0)
        #expect([0, 0.1, 0.2, 0.3, 0.4, 0.5].map(clock.page) == [0, 1, 1, 1, 2, 0])
        #expect(clock.page(at: 100.1) == 1)
        let middle = PlaybackClock(holds: [1, 3, 1], beatsPerSecond: 10, start: 2)
        #expect([0, 0.1].map(middle.page) == [2, 0])
    }

    @Test func gifDelaysDoNotDrift() {
        let delays = ExportTiming.gifDelays(holds: Array(repeating: 1, count: 120), beatsPerSecond: 12)
        #expect(delays.reduce(0, +) == 1000)
        #expect(Set(delays) == [8, 9])
        #expect(ExportTiming.gifDelays(holds: [12, 6], beatsPerSecond: 12) == [100, 50])
    }

    @Test func aShortVideoRepeatsWhole() {
        let frames = ExportTiming.videoFrames(holds: [1, 2], beatsPerSecond: 12)
        #expect(frames.count == 36)
        #expect(frames.prefix(6) == [0, 1, 1, 0, 1, 1])
        #expect(ExportTiming.videoFrames(holds: Array(repeating: 1, count: 10), beatsPerSecond: 12).count == 40)
        #expect(ExportTiming.videoFrames(holds: Array(repeating: 1, count: 50), beatsPerSecond: 12).count == 50)
    }

    @Test func exportSizesAreEven() {
        #expect(ExportTiming.pixelSize(of: PageShape.wide.size, longestSide: 800) == CGSize(width: 800, height: 600))
        #expect(ExportTiming.pixelSize(of: PageShape.tall.size, longestSide: 1920) == CGSize(width: 1440, height: 1920))
    }

    @Test func aBookSavesSoonAfterTheLastChangeAndNeverLate() {
        var timing = SaveTiming()
        #expect(timing.due == nil)
        timing.changed(at: 100)
        #expect(timing.due == 101)
        timing.changed(at: 105)
        #expect(timing.due == 106)
        timing.changed(at: 109.8)
        #expect(timing.due == 110)
        timing.saved()
        #expect(timing.due == nil)
    }
}
