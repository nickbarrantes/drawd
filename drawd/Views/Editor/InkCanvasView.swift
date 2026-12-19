import PencilKit
import UIKit

nonisolated extension PKDrawing {
    /// The same strokes in a drawing that PencilKit does not know. A canvas merges two versions
    /// of one drawing: load an older version, draw, and the newer strokes come back. So a canvas
    /// must never get a drawing that it, or another canvas, made.
    var unrelated: PKDrawing { PKDrawing(strokes: strokes) }
}

/// The live ink. PencilKit's own undo is off, because it could undo a stroke on a page that is
/// no longer showing.
final class InkCanvasView: PKCanvasView {
    private let noKeyboard = UIView()

    override var undoManager: UndoManager? { nil }

    func describe(_ drawing: PKDrawing) {
        let count = drawing.strokes.count
        accessibilityValue = count == 1 ? String(localized: "1 stroke") : String(localized: "\(count) strokes")
    }

    /// PencilKit's lasso selection accepts typed text, so the system shows a keyboard over the
    /// tools. The system looks up the responder chain for an input view, and finds this empty one.
    override var inputView: UIView? { noKeyboard }
}

/// Ink that shows and takes no touch. It has the same place and zoom as the live ink.
final class PictureCanvasView: PKCanvasView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        overrideUserInterfaceStyle = .light
        backgroundColor = .clear
        isOpaque = false
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override var undoManager: UndoManager? { nil }
    override var canBecomeFirstResponder: Bool { false }

    /// A canvas takes touches even when user interaction is off, so the ink below would get none.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { nil }

    func follow(_ ink: PKCanvasView) {
        if frame != ink.frame { frame = ink.frame }
        if minimumZoomScale != ink.minimumZoomScale { minimumZoomScale = ink.minimumZoomScale }
        if maximumZoomScale != ink.maximumZoomScale { maximumZoomScale = ink.maximumZoomScale }
        if zoomScale != ink.zoomScale { zoomScale = ink.zoomScale }
        if contentSize != ink.contentSize { contentSize = ink.contentSize }
        if contentInset != ink.contentInset { contentInset = ink.contentInset }
        if contentOffset != ink.contentOffset { contentOffset = ink.contentOffset }
    }
}
