import AVFoundation
import ImageIO
import PencilKit
import SwiftUI
import Testing
@testable import drawd

struct RenderingTests {
    private let renderer = PageRenderer()
    private let page = PageShape.wide.size

    /// Red, green, and blue at a page point, 0 to 255.
    private func color(_ picture: CGImage, _ x: CGFloat, _ y: CGFloat) throws -> [Int] {
        var pixel = [UInt8](repeating: 0, count: 4)
        let scale = CGFloat(picture.width) / page.width
        let context = try #require(CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                             space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(picture, in: CGRect(x: -x * scale, y: y * scale - CGFloat(picture.height) + 1,
                                         width: CGFloat(picture.width), height: CGFloat(picture.height)))
        return pixel.prefix(3).map(Int.init)
    }

    private func cel(_ color: UIColor, y: CGFloat = 300) -> Cel {
        Cel(drawing: PKDrawing(strokes: [.line(from: CGPoint(x: 100, y: y), to: CGPoint(x: 900, y: y), color: color)]))
    }

    private func picture(_ cels: [Cel]) async throws -> CGImage {
        try #require(await renderer.picture(of: cels, page: page, size: page, cached: false))
    }

    @Test func inkIsWhereItWasDrawnAndPaperIsWhite() async throws {
        let picture = try await picture([cel(.red)])
        #expect(picture.width == 1024 && picture.height == 768)
        let ink = try color(picture, 500, 300)
        #expect(ink[0] > 180 && ink[1] < 90 && ink[2] < 90, "\(ink)")
        #expect(try color(picture, 500, 468) == [255, 255, 255], "not upside down")
        #expect(try color(try await self.picture([]), 500, 300) == [255, 255, 255])
    }

    @Test func theTopLayerCoversTheOnesBelow() async throws {
        let blueOnTop = try color(try await picture([cel(.red), cel(.blue)]), 500, 300)
        #expect(blueOnTop[2] > blueOnTop[0])
        let redOnTop = try color(try await picture([cel(.blue), cel(.red)]), 500, 300)
        #expect(redOnTop[0] > redOnTop[2])
    }

    @Test func darkModeChangesNothing() async throws {
        var ink: [Int] = []
        let black = cel(.black)
        let before = UITraitCollection.current
        UITraitCollection.current = UITraitCollection(userInterfaceStyle: .dark)
        defer { UITraitCollection.current = before }
        ink = try color(try await picture([black]), 500, 300)
        #expect(ink.allSatisfy { $0 < 60 }, "\(ink)")
    }

    private func export(_ book: Book, _ format: ExportFormat) async throws -> (file: URL, exporter: BookExporter) {
        let exporter = BookExporter(renderer: renderer, root: URL.temporaryDirectory.appending(path: "drawdTests-\(UUID())"))
        return (try await exporter.export(book, as: format) { _ in }, exporter)
    }

    @Test func aGIFHasEveryPageAndItsTime() async throws {
        var book = Book.drawn(pages: 4)
        book.title = "A/B: cat"
        book.pages[2].hold = 6
        let (file, exporter) = try await export(book, .gif)
        #expect(file.lastPathComponent == "A-B- cat.gif")
        let gif = try #require(CGImageSourceCreateWithURL(file as CFURL, nil))
        #expect(CGImageSourceGetCount(gif) == 4)
        let delays = (0..<4).map { index -> Double in
            let properties = CGImageSourceCopyPropertiesAtIndex(gif, index, nil) as? [CFString: Any]
            let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            return gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double ?? 0
        }
        #expect(delays == [0.08, 0.09, 0.5, 0.08])
        let whole = CGImageSourceCopyProperties(gif, nil) as? [CFString: Any]
        #expect((whole?[kCGImagePropertyGIFDictionary] as? [CFString: Any])?[kCGImagePropertyGIFLoopCount] as? Int == 0)
        #expect(CGImageSourceCreateImageAtIndex(gif, 0, nil)?.width == 800)
        await exporter.removeOldFiles()
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func aShortVideoIsThreeSecondsLong() async throws {
        let (file, exporter) = try await export(.drawn(pages: 3), .video)
        let asset = AVURLAsset(url: file)
        let track = try #require(try await asset.loadTracks(withMediaType: .video).first)
        #expect(try await track.load(.naturalSize) == CGSize(width: 1920, height: 1440))
        #expect(abs(try await asset.load(.duration).seconds - 3) < 0.05)
        await exporter.removeOldFiles()
    }

    @Test func anExportThatIsCancelledLeavesNoFile() async throws {
        let root = URL.temporaryDirectory.appending(path: "drawdTests-\(UUID())")
        let exporter = BookExporter(renderer: renderer, root: root)
        let task = Task { try await exporter.export(.drawn(pages: 200), as: .video) { _ in } }
        try await Task.sleep(for: .milliseconds(200))
        task.cancel()
        await #expect(throws: (any Error).self) { try await task.value }
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path).isEmpty)
    }
}
