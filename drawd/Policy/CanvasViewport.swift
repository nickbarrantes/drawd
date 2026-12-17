import CoreGraphics

/// What part of the page shows. It does not depend on the size of the view, so a fold or a
/// rotation can place the canvas again from the same value.
nonisolated struct CanvasViewport: Equatable, Sendable {
    static let zoomRange: ClosedRange<CGFloat> = 1...8
    /// The space around a page that fits.
    static let margin: CGFloat = 12

    struct Placement: Equatable, Sendable {
        var scale: CGFloat
        var contentSize: CGSize
        var offset: CGPoint
        /// The space on each side of a page that is smaller than the view.
        var inset: CGSize
    }

    /// 1 means that the whole page fits.
    var zoom: CGFloat = 1
    /// The page point in the middle of the view.
    var center: CGPoint

    static func fitting(_ page: CGSize) -> CanvasViewport {
        CanvasViewport(center: CGPoint(x: page.width / 2, y: page.height / 2))
    }

    static func fitScale(page: CGSize, in view: CGSize) -> CGFloat {
        guard page.width > 0, page.height > 0 else { return 1 }
        let width = max(view.width - margin * 2, 1)
        let height = max(view.height - margin * 2, 1)
        return min(width / page.width, height / page.height)
    }

    func placement(page: CGSize, in view: CGSize) -> Placement {
        let zoom = min(max(zoom, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
        let scale = Self.fitScale(page: page, in: view) * zoom
        let content = CGSize(width: page.width * scale, height: page.height * scale)
        let inset = CGSize(width: max((view.width - content.width) / 2, 0),
                           height: max((view.height - content.height) / 2, 0))

        func offset(center: CGFloat, view: CGFloat, content: CGFloat, inset: CGFloat) -> CGFloat {
            let furthest = max(content - view + inset, -inset)
            return min(max(center * scale - view / 2, -inset), furthest)
        }
        return Placement(
            scale: scale, contentSize: content,
            offset: CGPoint(
                x: offset(center: center.x, view: view.width, content: content.width, inset: inset.width),
                y: offset(center: center.y, view: view.height, content: content.height, inset: inset.height)),
            inset: inset)
    }

    /// The viewport that a person made by hand with a pan or a pinch.
    static func read(scale: CGFloat, offset: CGPoint, page: CGSize, in view: CGSize) -> CanvasViewport {
        guard scale > 0 else { return .fitting(page) }
        return CanvasViewport(
            zoom: scale / fitScale(page: page, in: view),
            center: CGPoint(x: (offset.x + view.width / 2) / scale,
                            y: (offset.y + view.height / 2) / scale))
    }
}
