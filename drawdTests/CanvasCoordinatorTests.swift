import PencilKit
import Testing
import UIKit
@testable import drawd

struct CanvasCoordinatorTests {
    /// A coordinator with a clock that moves only when the coordinator sleeps.
    final class Harness {
        /// The coordinator can still be waiting when a test ends, so it owns this.
        final class State {
            var time: TimeInterval = 100
            var onSleep: () -> Void = {}
            var reports: [(address: CelAddress, strokes: Int)] = []
        }

        let state = State()
        let coordinator: CanvasCoordinator

        init() {
            let state = state
            let clock = CanvasCoordinator.Clock(
                now: { state.time },
                sleep: { seconds in
                    state.time += seconds
                    state.onSleep()
                    await Task.yield()
                })
            coordinator = CanvasCoordinator(view: PageCanvasView(pageSize: PageShape.wide.size), clock: clock)
            coordinator.onDrawing = { address, drawing in
                state.reports.append((address, drawing.strokes.count))
                return UUID()
            }
        }

        var reports: [(address: CelAddress, strokes: Int)] { state.reports }

        var ink: InkCanvasView { coordinator.view.ink }

        /// PencilKit changes its drawing, then tells its delegate.
        func reportStroke() {
            ink.drawing = ink.drawing.appending(PKDrawing(strokes: [.line()]))
            coordinator.canvasViewDrawingDidChange(ink)
        }
    }

    /// A swipe takes the touch from the ink, so it must be off while fingers draw.
    @Test func aSwipeIsOnOnlyWhenFingersDoNotDraw() {
        let harness = Harness()
        func swipes() -> [Bool] {
            (harness.coordinator.view.gestureRecognizers ?? []).filter { $0 is UISwipeGestureRecognizer }.map(\.isEnabled)
        }
        #expect(swipes() == [false, false])
        harness.coordinator.setFingersDraw(false)
        #expect(swipes() == [true, true])
        harness.coordinator.setFingersDraw(true)
        #expect(swipes() == [false, false])
    }

    let first = CelAddress(pageID: UUID(), layerID: UUID())
    let second = CelAddress(pageID: UUID(), layerID: UUID())
    let twoStrokes = Cel().with(PKDrawing(strokes: [.line(), .line()]))

    @Test func aStrokeGoesToTheDrawingItWasMadeOn() {
        let harness = Harness()
        harness.coordinator.load(Cel(), at: first)
        harness.coordinator.canvasViewDidBeginUsingTool(harness.ink)
        harness.coordinator.canvasViewDidEndUsingTool(harness.ink)
        harness.reportStroke()
        #expect(harness.reports.count == 1)
        #expect(harness.reports.first?.address == first)
        #expect(harness.reports.first?.strokes == 1)
    }

    @Test func aLateStrokeGoesToItsOwnDrawingAndTheNextOneIsUntouched() async {
        let harness = Harness()
        harness.coordinator.load(Cel(), at: first)
        harness.coordinator.canvasViewDidBeginUsingTool(harness.ink)
        harness.coordinator.canvasViewDidEndUsingTool(harness.ink)

        harness.coordinator.load(twoStrokes, at: second)
        #expect(harness.ink.drawing.strokes.isEmpty, "the canvas waits for the late stroke")

        var isReported = false
        harness.state.onSleep = {
            guard !isReported else { return }
            isReported = true
            harness.reportStroke()
        }
        await harness.coordinator.settle()
        await waitUntil { harness.ink.drawing.strokes.count == 2 }

        #expect(harness.reports.map(\.address) == [first])
        #expect(harness.reports.map(\.strokes) == [1])
        #expect(harness.ink.drawing.strokes.count == 2)
    }

    @Test func aCancelledStrokeDoesNotBlockTheNextDrawing() async {
        let harness = Harness()
        harness.coordinator.load(Cel(), at: first)
        harness.coordinator.canvasViewDidBeginUsingTool(harness.ink)
        harness.coordinator.canvasViewDidEndUsingTool(harness.ink)
        harness.coordinator.load(twoStrokes, at: second)
        await waitUntil { harness.ink.drawing.strokes.count == 2 }

        #expect(harness.reports.isEmpty)
        #expect(harness.ink.drawing.strokes.count == 2)
    }

    @Test func aChangeOfWhoDrawsWaitsForTheStrokeAndSurvivesACancel() async {
        let harness = Harness()
        harness.coordinator.load(Cel(), at: first)
        harness.coordinator.setFingersDraw(true)
        #expect(harness.ink.drawingPolicy == .anyInput)

        harness.coordinator.canvasViewDidBeginUsingTool(harness.ink)
        harness.coordinator.setFingersDraw(false)
        #expect(harness.ink.drawingPolicy == .anyInput, "the stroke is not finished")

        harness.coordinator.canvasViewDidEndUsingTool(harness.ink)
        await waitUntil { harness.ink.drawingPolicy == .pencilOnly }
        #expect(harness.ink.drawingPolicy == .pencilOnly)
    }

    @Test func aDrawingSetByCodeIsNotReported() {
        let harness = Harness()
        harness.coordinator.load(twoStrokes, at: first)
        harness.coordinator.canvasViewDrawingDidChange(harness.ink)
        #expect(harness.reports.isEmpty)
    }

    @Test func aLateStrokeIsNotRemovedByAnOlderVersionOfItsDrawing() async {
        let harness = Harness()
        harness.coordinator.load(Cel(), at: first)
        harness.coordinator.canvasViewDidBeginUsingTool(harness.ink)
        harness.coordinator.canvasViewDidEndUsingTool(harness.ink)
        harness.coordinator.load(Cel(), at: first)
        // The stroke is on the canvas, but PencilKit does not report it.
        harness.ink.drawing = PKDrawing(strokes: [.line()])
        await harness.coordinator.settle()
        for _ in 0..<100 { await Task.yield() }

        #expect(harness.reports.map(\.strokes) == [1])
        #expect(harness.ink.drawing.strokes.count == 1)
    }

    @Test func aChangeOfInkKeepsTheLassoSelection() {
        let harness = Harness()
        let selected: Set = [twoStrokes.drawing.strokes[0].id]
        var settings = ToolSettings()
        settings.tool = .lasso
        harness.coordinator.load(twoStrokes, at: first, selecting: selected)
        harness.coordinator.use(settings)
        harness.ink.selection = selected
        settings.color = InkColor.palette[2]
        harness.coordinator.use(settings)
        #expect(harness.ink.selection == selected)
    }

    @Test func aSelectionDoesNotShowAKeyboard() throws {
        let input = try #require(Harness().ink.inputView)
        #expect(input.bounds.isEmpty)
    }

    @Test func pencilKitHasNoUndoOfItsOwn() {
        #expect(Harness().ink.undoManager == nil)
    }

    private func waitUntil(_ isTrue: () -> Bool) async {
        for _ in 0..<1_000 where !isTrue() {
            await Task.yield()
        }
    }
}
