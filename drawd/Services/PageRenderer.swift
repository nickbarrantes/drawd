import CoreGraphics
import PencilKit
import UIKit

/// Turns drawings into a picture on white paper.
nonisolated protocol PageRendering: Sendable {
    /// - Parameters:
    ///   - cels: the drawings, bottom first.
    ///   - size: the size of the picture in pixels.
    func picture(of cels: [Cel], page: CGSize, size: CGSize, cached: Bool) async -> CGImage?
}

/// Thumbnails and export use this. The editor and playback show live canvases.
actor PageRenderer: PageRendering {
    private struct Key: Hashable {
        var revisions: [UUID]
        var width: Int
        var height: Int
    }

    private final class Box: NSObject {
        let key: Key
        init(_ key: Key) { self.key = key }
        override var hash: Int { key.hashValue }
        override func isEqual(_ other: Any?) -> Bool { (other as? Box)?.key == key }
    }

    private let cache = NSCache<Box, CGImage>()

    init(cacheLimit: Int = 64 << 20) {
        cache.totalCostLimit = cacheLimit
    }

    func picture(of cels: [Cel], page: CGSize, size: CGSize, cached: Bool) async -> CGImage? {
        let box = Box(Key(revisions: cels.map(\.revision), width: Int(size.width), height: Int(size.height)))
        if cached, let picture = cache.object(forKey: box) { return picture }
        guard !Task.isCancelled else { return nil }
        let picture = Self.draw(cels.merged, page: page, size: size)
        if cached, let picture { cache.setObject(picture, forKey: box, cost: picture.bytesPerRow * picture.height) }
        return picture
    }

    private static func draw(_ drawing: PKDrawing, page: CGSize, size: CGSize) -> CGImage? {
        guard let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height),
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        let frame = CGRect(origin: .zero, size: size)
        context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
        context.fill(frame)
        guard !drawing.strokes.isEmpty else { return context.makeImage() }

        // Paper is always white, so ink must not turn light in dark mode.
        var ink: CGImage?
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            ink = drawing.image(from: CGRect(origin: .zero, size: page), scale: size.width / page.width).cgImage
        }
        guard let ink else { return nil }
        context.interpolationQuality = .high
        context.draw(ink, in: frame)
        return context.makeImage()
    }
}
