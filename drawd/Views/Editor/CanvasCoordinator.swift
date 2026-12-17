import PencilKit
import UIKit

/// Connects the live ink to the rest of the app. It knows which drawing the canvas holds, and
/// gives each finished stroke back to that drawing only.
final class CanvasCoordinator: NSObject, PKCanvasViewDelegate {
    struct Clock {
        var now: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
        var sleep: (TimeInterval) async -> Void = { try? await Task.sleep(for: .seconds($0)) }
    }

    /// Takes a changed drawing and the address it belongs to. Returns its new revision.
    var onDrawing: (CelAddress, PKDrawing) -> UUID? = { _, _ in nil }

    let view: PageCanvasView
    private let clock: Clock
    private var settling = CanvasSettling()
    private var loaded: (address: CelAddress, revision: UUID, drawing: PKDrawing)?
    private var next: (address: CelAddress, cel: Cel)?
    private var loading: Task<Void, Never>?

    init(view: PageCanvasView, clock: Clock = Clock()) {
        self.view = view
        self.clock = clock
        super.init()
        view.ink.delegate = self
        view.ink.drawingGestureRecognizer.addTarget(self, action: #selector(drawingGestureChanged))
    }

    // MARK: Loading

    /// Shows a drawing. If a stroke is not finished, the stroke goes to its own drawing first.
    func load(_ cel: Cel, at address: CelAddress) {
        if let loaded, loaded.address == address, loaded.revision == cel.revision {
            next = nil
            return
        }
        next = (address, cel)
        if settling.isSettled(at: clock.now()) {
            loadNext()
        } else if loading == nil {
            loading = Task {
                await settle()
                loadNext()
                loading = nil
            }
        }
    }

    private func loadNext() {
        collectInk()
        guard let next else { return }
        self.next = nil
        loaded = (next.address, next.cel.revision, next.cel.drawing)
        view.ink.drawing = next.cel.drawing
    }

    /// Waits until the canvas has reported its last stroke, and gives that stroke back.
    func settle() async {
        while !settling.isSettled(at: clock.now()) {
            let rest = settling.deadline.map { $0 - clock.now() } ?? 0.02
            await clock.sleep(min(max(rest, 0.001), 0.02))
        }
        collectInk()
    }

    /// Gives the drawing on the canvas back, if it is not the one that was loaded. A drawing
    /// that code put on the canvas is equal to it.
    private func collectInk() {
        guard let loaded, view.ink.drawing != loaded.drawing else { return }
        let drawing = view.ink.drawing
        let revision = onDrawing(loaded.address, drawing) ?? loaded.revision
        self.loaded = (loaded.address, revision, drawing)
    }

    // MARK: PKCanvasViewDelegate

    func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView) {
        settling.toolBegan()
    }

    func canvasViewDidEndUsingTool(_ canvasView: PKCanvasView) {
        settling.toolEnded(at: clock.now())
    }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        settling.drawingChanged()
        collectInk()
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        view.inkMoved()
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        view.inkMoved()
    }

    @objc private func drawingGestureChanged(_ gesture: UIGestureRecognizer) {
        switch gesture.state {
        case .ended, .cancelled, .failed: settling.toolEnded(at: clock.now())
        default: break
        }
    }
}
