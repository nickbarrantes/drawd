import UIKit

/// Notices a Pencil on the page. It never recognizes, so it takes no touch from the ink.
final class PencilSensor: UIGestureRecognizer {
    var onPencil: () -> Void = {}

    override init(target: Any?, action: Selector?) {
        super.init(target: target, action: action)
        cancelsTouchesInView = false
        delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if touches.contains(where: { $0.type == .pencil }) { onPencil() }
        state = .failed
    }
}
