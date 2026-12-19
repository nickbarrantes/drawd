import Foundation
import PencilKit
import Testing
@testable import drawd

struct EditorViewModelTests {
    /// A canvas whose last stroke arrives late.
    final class LateCanvas: LiveCanvas {
        var isSettled = true
        var onSettle: () -> Void = {}

        func settle() async {
            await Task.yield()
            guard !isSettled else { return }
            isSettled = true
            onSettle()
        }
    }

    private let line = PKDrawing(strokes: [.line()])

    private func waitUntil(_ isTrue: () async -> Bool) async {
        for _ in 0..<2_000 where await !isTrue() { try? await Task.sleep(for: .milliseconds(2)) }
    }

    @Test func nextWaitsForTheStrokeAndAddsAPage() async {
        let model = EditorViewModel.test()
        let canvas = LateCanvas()
        model.canvas = canvas
        let first = model.address
        canvas.isSettled = false
        canvas.onSettle = { _ = model.inkChanged(line, at: first) }

        model.next()
        #expect(model.book.pages.count == 1, "the page is empty until its stroke arrives")
        await waitUntil { model.book.pages.count == 2 }
        #expect(model.pageNumber == 2)
        #expect(model.book.cel(at: first).drawing.strokes.count == 1)
        #expect(model.cel.isEmpty)
    }

    @Test func tenFastPagesKeepTheirOwnInk() {
        let model = EditorViewModel.test()
        for count in 1...10 {
            _ = model.inkChanged(PKDrawing(strokes: (0..<count).map { _ in .line() }), at: model.address)
            model.next()
        }
        #expect(model.book.pages.count == 11)
        #expect(model.book.pages.dropLast().map { $0.cels.values.first?.drawing.strokes.count } == (1...10).map { $0 })
        for _ in 0..<20 { model.undo() }
        #expect(model.book.isBlank)
        #expect(model.book.pages.count == 1)
        #expect(!model.history.canUndo)
        for _ in 0..<20 { model.redo() }
        #expect(model.book.pages.count == 11)
    }

    @Test func pagesCanBeAddedBeforeAnyDrawing() {
        let model = EditorViewModel.test()
        for _ in 0..<3 {
            #expect(model.nextFlip == .addPage)
            model.next()
        }
        #expect(model.book.pages.count == 4)
        #expect(model.pageNumber == 4)
        model.previous()
        #expect(model.nextFlip == .go(model.book.pages[3].id))
    }

    @Test func everyLayerHasItsOwnPicture() throws {
        let model = EditorViewModel.test(.drawn(pages: 2))
        let drawing = try #require(model.layer)
        model.edit(.addBackgroundLayer)
        let background = try #require(model.layer)
        #expect(model.cel(on: background).isEmpty)
        _ = model.inkChanged(line, at: model.address)
        #expect(model.cel(on: background) == model.cel)
        #expect(model.cel(on: drawing) == model.book.pages[0].cels[drawing.id])
        model.next()
        #expect(model.cel(on: background) == model.cel, "the background is the same on every page")
        #expect(model.cel(on: drawing) == model.book.pages[1].cels[drawing.id])
    }

    @Test func actionsThatWaitRunInOrder() async {
        let model = EditorViewModel.test(.drawn(pages: 5))
        let canvas = LateCanvas()
        model.canvas = canvas
        canvas.isSettled = false
        let ids = model.book.pages.map(\.id)
        model.go(to: ids[3])
        model.next()
        model.edit(.setHold(ids[4], 3))
        model.previous()
        #expect(model.pageNumber == 1)
        await waitUntil { model.pageNumber == 4 }
        #expect(model.pageNumber == 4)
        #expect(model.book.pages[4].hold == 3)
    }

    @Test func lateInkForAnotherPageDoesNotFlipBack() {
        let model = EditorViewModel.test(.drawn(pages: 2))
        let first = model.address
        model.next()
        let second = model.cel
        #expect(model.inkChanged(PKDrawing(strokes: [.line(), .line()]), at: first) != nil)
        #expect(model.pageNumber == 2)
        #expect(model.cel == second)
        #expect(model.book.cel(at: first).drawing.strokes.count == 2)
        model.undo()
        #expect(model.pageNumber == 1, "undo goes to where the change was")
        #expect(model.cel.drawing.strokes.count == 1)
    }

    @Test func aRunOfColorsIsOneUndoStep() {
        let model = EditorViewModel.test(.drawn(pages: 1))
        let before = model.cel
        model.selectionChanged([before.drawing.strokes[0].id])
        for color in InkColor.palette { model.pick(color) }
        #expect(model.cel != before)
        model.undo()
        #expect(model.cel == before)
        #expect(!model.history.canUndo)
        #expect(model.selectedStrokes.isEmpty)
    }

    @Test func aFlipDropsTheSelection() {
        let model = EditorViewModel.test(.drawn(pages: 2))
        model.selectionChanged([model.cel.drawing.strokes[0].id])
        model.next()
        #expect(model.selectedStrokes.isEmpty)
    }

    @Test func playbackLoopsAndReturnsToItsPage() {
        let ticker = ManualTicker()
        let model = EditorViewModel.test(.drawn(pages: 3), ticker: ticker)
        model.next()
        #expect(!model.stack.pageBefore.isEmpty)
        model.togglePlayback()
        #expect(model.playback.film?.page == 1)
        #expect(model.stack.onionSkin == nil)
        ticker.onTick?(1.0 / 12)
        #expect(model.playback.film?.page == 2)
        ticker.onTick?(2.0 / 12)
        #expect(model.playback.film?.page == 0)
        model.togglePlayback()
        #expect(!model.playback.isPlaying)
        #expect(model.pageNumber == 2)

        model.togglePlayback()
        model.go(to: model.book.pages[2].id)
        #expect(!model.playback.isPlaying, "a tap on the strip stops it")
        #expect(model.pageNumber == 3)
    }

    @Test func aBackgroundLayerStaysWhenThePageChanges() {
        let model = EditorViewModel.test(.drawn(pages: 2))
        model.edit(.addBackgroundLayer)
        _ = model.inkChanged(line, at: model.address)
        let cel = model.cel
        model.next()
        #expect(model.cel == cel)
        #expect(model.layer?.isBackground == true)
    }

    @Test func aChangedBookSavesByItself() async {
        let books = MemoryBookStore()
        let model = EditorViewModel.test(books: books)
        _ = model.inkChanged(line, at: model.address)
        await waitUntil { await !books.saved.isEmpty }
        #expect(await books.saved.last?.isBlank == false)
    }

    @Test func closingSavesAndThrowsAwayABlankBook() async {
        let books = MemoryBookStore()
        var closed = 0
        let drawn = EditorViewModel.test(books: books) { closed += 1 }
        _ = drawn.inkChanged(line, at: drawn.address)
        drawn.close()
        await waitUntil { closed == 1 }
        #expect(await books.saved.map(\.id) == [drawn.book.id])

        let blank = EditorViewModel.test(books: books) { closed += 1 }
        blank.close()
        await waitUntil { closed == 2 }
        #expect(await books.saved.count == 1)
        #expect(await books.deleted == [blank.book.id])
    }

    @Test func aBookThatDoesNotSaveStaysOpen() async {
        let books = MemoryBookStore()
        await books.fill(true)
        var isClosed = false
        let model = EditorViewModel.test(books: books) { isClosed = true }
        _ = model.inkChanged(line, at: model.address)
        model.close()
        await waitUntil { model.isCloseBlocked }
        #expect(model.isCloseBlocked && model.isSaveFailing && !isClosed)

        await books.fill(false)
        model.close()
        await waitUntil { isClosed }
        #expect(isClosed)
        #expect(await books.saved.count == 1)
    }

    @Test func twoTapsOnBooksCloseOnce() async {
        var closed = 0
        let model = EditorViewModel.test(.drawn(pages: 1)) { closed += 1 }
        model.close()
        model.close()
        await waitUntil { closed > 0 }
        try? await Task.sleep(for: .milliseconds(50))
        #expect(closed == 1)
    }

    @Test func closeWaitsForASaveThatRuns() async {
        let books = MemoryBookStore()
        var closed = 0
        let model = EditorViewModel.test(.drawn(pages: 1), books: books) { closed += 1 }
        await books.slowDown()
        model.next()
        model.leaveForeground()
        while await !books.isSaving { await Task.yield() }

        model.close()
        try? await Task.sleep(for: .milliseconds(100))
        #expect(closed == 0)

        await books.fill(true)
        await books.finishSaves()
        await waitUntil { model.isCloseBlocked }
        #expect(model.isCloseBlocked)
        #expect(closed == 0)
    }
}
