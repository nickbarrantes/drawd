import CoreGraphics

/// Where the page and the controls go in the editor. Both always show, and neither touches
/// the fold of a half-open iPhone Duo.
nonisolated struct EditorLayout: Equatable, Sendable {
    var page: CGRect
    var controls: CGRect

    /// The height of the controls in a row, or their width in a column.
    static let stripThickness: CGFloat = 96

    /// - Parameter fold: the active division region, in the coordinates of `bounds`.
    static func make(in bounds: CGRect, fold: CGRect?) -> EditorLayout {
        guard let fold = fold?.intersection(bounds), !fold.isNull, fold.width > 0, fold.height > 0 else {
            return flat(in: bounds)
        }

        let runsSideToSide = fold.width > fold.height
        let before: CGRect
        let after: CGRect
        if runsSideToSide {
            before = CGRect(x: bounds.minX, y: bounds.minY,
                            width: bounds.width, height: fold.minY - bounds.minY)
            after = CGRect(x: bounds.minX, y: fold.maxY,
                           width: bounds.width, height: bounds.maxY - fold.maxY)
        } else {
            before = CGRect(x: bounds.minX, y: bounds.minY,
                            width: fold.minX - bounds.minX, height: bounds.height)
            after = CGRect(x: fold.maxX, y: bounds.minY,
                           width: bounds.maxX - fold.maxX, height: bounds.height)
        }

        let roomBefore = runsSideToSide ? before.height : before.width
        let roomAfter = runsSideToSide ? after.height : after.width
        guard roomBefore >= stripThickness * 2, roomAfter >= stripThickness else {
            // The fold is at an edge, as in one half of Split View. Use the larger side.
            return flat(in: roomBefore >= roomAfter ? before : after)
        }

        var controls = after
        if runsSideToSide {
            controls.size.height = stripThickness
        } else {
            controls.size.width = stripThickness
        }
        return EditorLayout(page: before, controls: controls)
    }

    private static func flat(in area: CGRect) -> EditorLayout {
        let isWide = area.width > area.height
        let thickness = min(stripThickness, (isWide ? area.width : area.height) / 2)
        let parts = area.divided(atDistance: thickness, from: isWide ? .maxXEdge : .maxYEdge)
        return EditorLayout(page: parts.remainder, controls: parts.slice)
    }
}
