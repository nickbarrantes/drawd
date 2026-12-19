import CoreGraphics
import Foundation

/// How long each page shows in an exported file.
nonisolated enum ExportTiming {
    static let shortestVideo: TimeInterval = 3

    /// A GIF stores a delay in hundredths of a second, and most beats do not fit. The running
    /// total is rounded, not each delay, so the error does not grow.
    static func gifDelays(holds: [Int], beatsPerSecond: Int) -> [Int] {
        var beats = 0
        var written = 0
        return holds.map { hold in
            beats += hold
            let end = Int((Double(beats) * 100 / Double(beatsPerSecond)).rounded())
            defer { written = end }
            return end - written
        }
    }

    /// The index of the page in each video frame, one frame for each beat. A short loop repeats,
    /// always whole, until the video is long enough for other apps to accept it.
    static func videoFrames(holds: [Int], beatsPerSecond: Int) -> [Int] {
        let loop = holds.enumerated().flatMap { Array(repeating: $0.offset, count: $0.element) }
        guard !loop.isEmpty else { return [] }
        let least = shortestVideo * Double(beatsPerSecond)
        let loops = max(Int((least / Double(loop.count)).rounded(.up)), 1)
        return Array(repeating: loop, count: loops).flatMap { $0 }
    }

    /// The size of a page with this longest side. Both sides are even, which H.264 needs.
    static func pixelSize(of page: CGSize, longestSide: CGFloat) -> CGSize {
        let scale = longestSide / max(page.width, page.height)
        return CGSize(width: (page.width * scale / 2).rounded() * 2, height: (page.height * scale / 2).rounded() * 2)
    }
}
