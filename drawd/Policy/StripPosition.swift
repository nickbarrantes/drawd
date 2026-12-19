import CoreGraphics

/// Which page is in the middle of the strip.
nonisolated enum StripPosition {
    /// - Parameters:
    ///   - offset: how far the strip is from its start, where the first page is in the middle.
    ///   - step: the length of one page and the space after it.
    static func index(offset: CGFloat, step: CGFloat, count: Int) -> Int {
        guard step > 0, count > 0 else { return 0 }
        return min(max(Int((offset / step).rounded()), 0), count - 1)
    }
}
