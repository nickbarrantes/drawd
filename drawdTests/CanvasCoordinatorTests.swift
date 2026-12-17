import PencilKit
import Testing
import UIKit
@testable import drawd

struct CanvasCoordinatorTests {
    /// A coordinator with a clock that moves only when the coordinator sleeps.
    final class Harness {
        var time: TimeInterval = 100
        var onSleep: () -> Void = {}
        var reports: [(address: CelAddress, strokes: Int)] = []
        private(set) var coordinator: CanvasCoordinator!

        init() {
            let clock = CanvasCoordinator.Clock(
                now: { [unowned self] in time },
                sleep: { [unowned self] seconds in
                    time += seconds
                    onSleep()
                    await Task.yield()
                })
            coordinator = CanvasCoordinator(view: PageCanvasView(pageSize: PageShape.wide.size), clock: clock)
            coordinator.onDrawing = { [unowned self] address, drawing in
                reports.append((address, drawing.strokes.count))
                return UUID()
            }
        }

        var ink: InkCanvasView { coordinator.view.ink }

        /// PencilKit changes its drawing, then tells its delegate.
        func reportStroke() {
            ink.drawing = ink.drawing.appending(PKDrawing(strokes: [.line()]))
            coordinator.canvasViewDrawingDidChange(ink)
        }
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
        harness.onSleep = {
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

    @Test func aDrawingSetByCodeIsNotReported() {
        let harness = Harness()
        harness.coordinator.load(twoStrokes, at: first)
        harness.coordinator.canvasViewDrawingDidChange(harness.ink)
        #expect(harness.reports.isEmpty)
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
