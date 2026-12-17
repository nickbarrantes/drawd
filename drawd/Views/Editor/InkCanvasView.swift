import PencilKit
import UIKit

/// The live ink. PencilKit's own undo is off, because it could undo a stroke on a page that is
/// no longer showing.
final class InkCanvasView: PKCanvasView {
    override var undoManager: UndoManager? { nil }
}
