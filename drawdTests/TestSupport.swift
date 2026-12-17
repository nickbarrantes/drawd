import PencilKit
import UIKit

extension UIView {
    func firstSubview<T: UIView>(of type: T.Type) -> T? {
        if let match = self as? T { return match }
        for subview in subviews {
            if let match = subview.firstSubview(of: type) { return match }
        }
        return nil
    }
}

nonisolated extension PKStroke {
    /// A short straight stroke, for tests.
    static func line(from start: CGPoint = CGPoint(x: 100, y: 100),
                     to end: CGPoint = CGPoint(x: 200, y: 200),
                     color: UIColor = .black) -> PKStroke {
        let points = (0...4).map { step in
            let t = CGFloat(step) / 4
            return PKStrokePoint(
                location: CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t),
                timeOffset: TimeInterval(t), size: CGSize(width: 6, height: 6), opacity: 1,
                force: 1, azimuth: 0, altitude: .pi / 2)
        }
        return PKStroke(ink: PKInk(.pen, color: color),
                        path: PKStrokePath(controlPoints: points, creationDate: Date(timeIntervalSince1970: 0)))
    }
}
