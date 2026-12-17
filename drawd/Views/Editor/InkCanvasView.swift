import PencilKit
import UIKit

/// The live ink. PencilKit's own undo is off, because it could undo a stroke on a page that is
/// no longer showing.
final class InkCanvasView: PKCanvasView {
    private let noKeyboard = UIView()

    override var undoManager: UndoManager? { nil }

    /// PencilKit's lasso selection accepts typed text, so the system shows a keyboard over the
    /// tools. The system looks up the responder chain for an input view, and finds this empty one.
    override var inputView: UIView? { noKeyboard }
}
