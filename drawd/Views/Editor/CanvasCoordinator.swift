import PencilKit
import UIKit

/// Connects the live ink to the rest of the app. It knows which drawing the canvas holds, and
/// gives each finished stroke back to that drawing only.
final class CanvasCoordinator: NSObject, PKCanvasViewDelegate, LiveCanvas {
    struct Clock {
        var now: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
        var sleep: (TimeInterval) async -> Void = { try? await Task.sleep(for: .seconds($0)) }
    }

    /// Takes a changed drawing and the address it belongs to. Returns its new revision.
    var onDrawing: (CelAddress, PKDrawing) -> UUID? = { _, _ in nil }
    var onSelection: (Set<UUID>) -> Void = { _ in }
    var onPencil: () -> Void = {}
    var onSwipe: (UISwipeGestureRecognizer.Direction) -> Void = { _ in }

    let view: PageCanvasView
    private let clock: Clock
    private var settling = CanvasSettling()
    private var loaded: (address: CelAddress, revision: UUID, drawing: PKDrawing)?
    private var next: (address: CelAddress, cel: Cel, selection: Set<UUID>)?
    private var loading: Task<Void, Never>?
    private var fingersDraw = true
    private var tools: ToolSettings?
    private let pencilSensor = PencilSensor()
    private var swipes: [UISwipeGestureRecognizer] = []
    private var lastPencil: TimeInterval?
    private var stack: PageStack?
    private var filmPage: Int?

    init(view: PageCanvasView, clock: Clock = Clock()) {
        self.view = view
        self.clock = clock
        super.init()
        view.ink.delegate = self
        view.ink.drawingGestureRecognizer.addTarget(self, action: #selector(drawingGestureChanged))
        pencilSensor.onPencil = { [weak self] in self?.pencilTouched() }
        view.addGestureRecognizer(pencilSensor)
        for direction in [UISwipeGestureRecognizer.Direction.left, .right] {
            let swipe = UISwipeGestureRecognizer(target: self, action: #selector(swiped))
            swipe.direction = direction
            swipe.allowedTouchTypes = [UITouch.TouchType.direct.rawValue as NSNumber]
            swipe.isEnabled = false
            view.addGestureRecognizer(swipe)
            swipes.append(swipe)
        }
    }

    // MARK: Around the ink

    func show(_ stack: PageStack) {
        guard stack != self.stack else { return }
        let old = self.stack
        self.stack = stack
        if stack.under != old?.under { view.show(stack.under.isEmpty ? nil : stack.under.merged, in: .under) }
        if stack.pageBefore != old?.pageBefore || stack.pageAfter != old?.pageAfter {
            view.show(stack.onionSkin, in: .onionSkin)
        }
        if stack.below != old?.below { view.show(stack.below.isEmpty ? nil : stack.below.merged, in: .below) }
        if stack.above != old?.above { view.show(stack.above.isEmpty ? nil : stack.above.merged, in: .above) }
        view.ink.isHidden = !stack.isInkVisible
    }

    func show(_ film: PlaybackViewModel.Film?) {
        guard film?.page != filmPage else { return }
        filmPage = film?.page
        view.show(film?.drawing, in: .film)
    }

    // MARK: Tools and input

    /// A new lasso tool drops the selection, so a change of ink does not replace the lasso.
    func use(_ settings: ToolSettings) {
        guard settings != tools else { return }
        let keepsLasso = settings.tool == .lasso && tools?.tool == .lasso
        tools = settings
        if !keepsLasso { view.ink.tool = settings.pencilKitTool }
    }

    /// A change waits for the end of a stroke, so the stroke that shows the app its first
    /// Pencil is not cancelled.
    func setFingersDraw(_ fingersDraw: Bool) {
        self.fingersDraw = fingersDraw
        applyInput()
    }

    private func pencilTouched() {
        lastPencil = clock.now()
        onPencil()
    }

    @objc private func swiped(_ swipe: UISwipeGestureRecognizer) {
        let sincePencil = isSettled ? lastPencil.map { clock.now() - $0 } : 0
        guard InputPolicy.swipeFlips(fingersDraw: fingersDraw, sincePencil: sincePencil) else { return }
        onSwipe(swipe.direction)
    }

    private func applyInput() {
        guard settling.isSettled(at: clock.now()) else { return }
        // A swipe takes the touch from the ink, so a finger that draws could not draw sideways.
        for swipe in swipes { swipe.isEnabled = !fingersDraw }
        let policy: PKCanvasViewDrawingPolicy = fingersDraw ? .anyInput : .pencilOnly
        if view.ink.drawingPolicy != policy { view.ink.drawingPolicy = policy }
    }

    // MARK: Loading

    /// Shows a drawing. If a stroke is not finished, the stroke goes to its own drawing first.
    func load(_ cel: Cel, at address: CelAddress, selecting selection: Set<UUID> = []) {
        if let loaded, loaded.address == address, loaded.revision == cel.revision {
            next = nil
            return
        }
        next = (address, cel, selection)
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
        let drawing = next.cel.drawing.unrelated
        loaded = (next.address, next.cel.revision, drawing)
        view.ink.drawing = drawing
        view.ink.describe(drawing)
        let selection = next.selection.intersection(next.cel.drawing.strokes.map(\.id))
        if !selection.isEmpty { view.ink.selection = selection }
    }

    var isSettled: Bool { settling.isSettled(at: clock.now()) }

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
        view.ink.describe(drawing)
        // A version that waits was made before this stroke, so it would remove the stroke.
        if next?.address == loaded.address { next = nil }
    }

    // MARK: PKCanvasViewDelegate

    func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView) {
        settling.toolBegan()
    }

    func canvasViewDidEndUsingTool(_ canvasView: PKCanvasView) {
        toolEnded()
    }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        settling.drawingChanged()
        collectInk()
        applyInput()
    }

    func canvasViewSelectionDidChange(_ canvasView: PKCanvasView) {
        onSelection(canvasView.selection)
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        view.inkMoved()
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        view.inkMoved()
    }

    private func toolEnded() {
        if lastPencil != nil { lastPencil = clock.now() }
        settling.toolEnded(at: clock.now())
        // A cancelled stroke has no report, so do not wait for one to change who draws.
        Task {
            await settle()
            applyInput()
        }
    }

    @objc private func drawingGestureChanged(_ gesture: UIGestureRecognizer) {
        switch gesture.state {
        case .ended, .cancelled, .failed: toolEnded()
        default: break
        }
    }
}
