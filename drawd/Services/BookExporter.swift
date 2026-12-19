import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

nonisolated enum ExportFormat: String, Identifiable, CaseIterable, Sendable {
    case gif, video

    var id: Self { self }
}

/// Writes a book to a file that other apps can open.
nonisolated protocol BookExporting: Sendable {
    /// Returns a file in a folder of its own. Stops if the task is cancelled.
    func export(_ book: Book, as format: ExportFormat,
                progress: @escaping @Sendable (Double) async -> Void) async throws -> URL
    /// Deletes every exported file. Not when the share sheet closes: the system can still copy
    /// the file then, for example while it asks to add to Photos.
    func removeOldFiles() async
}

nonisolated enum ExportError: Error {
    case noPicture
    case notWritten
}

actor BookExporter: BookExporting {
    private let renderer: any PageRendering
    private let root: URL

    init(renderer: any PageRendering, root: URL = URL.temporaryDirectory.appending(path: "Exports")) {
        self.renderer = renderer
        self.root = root
    }

    func export(_ book: Book, as format: ExportFormat,
                progress: @escaping @Sendable (Double) async -> Void) async throws -> URL {
        let folder = root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = book.title.components(separatedBy: CharacterSet(charactersIn: "/:\\").union(.controlCharacters))
            .joined(separator: "-").trimmingCharacters(in: .whitespaces)
        let file = folder.appending(path: name.isEmpty ? "drawd" : name)
            .appendingPathExtension(format == .gif ? "gif" : "mp4")
        do {
            switch format {
            case .gif: try await writeGIF(book, to: file, progress: progress)
            case .video: try await writeVideo(book, to: file, progress: progress)
            }
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
        return file
    }

    func removeOldFiles() {
        try? FileManager.default.removeItem(at: root)
    }

    private func picture(_ book: Book, page: Int, size: CGSize) async throws -> CGImage {
        try Task.checkCancellation()
        let cels = book.visibleCels(on: book.pages[page])
        guard let picture = await renderer.picture(of: cels, page: book.shape.size, size: size, cached: false) else {
            try Task.checkCancellation()
            throw ExportError.noPicture
        }
        return picture
    }

    // MARK: GIF

    private func writeGIF(_ book: Book, to file: URL, progress: @Sendable (Double) async -> Void) async throws {
        let size = ExportTiming.pixelSize(of: book.shape.size, longestSide: 800)
        let delays = ExportTiming.gifDelays(holds: book.pages.map(\.hold), beatsPerSecond: book.speed.beatsPerSecond)
        guard let gif = CGImageDestinationCreateWithURL(file as CFURL, UTType.gif.identifier as CFString,
                                                        book.pages.count, nil) else { throw ExportError.notWritten }
        // 0 loops forever.
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for (page, delay) in delays.enumerated() {
            let seconds = Double(delay) / 100
            let properties = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: seconds,
                                                              kCGImagePropertyGIFUnclampedDelayTime: seconds]]
            CGImageDestinationAddImage(gif, try await picture(book, page: page, size: size), properties as CFDictionary)
            await progress(Double(page + 1) / Double(delays.count))
        }
        guard CGImageDestinationFinalize(gif) else { throw ExportError.notWritten }
    }

    // MARK: Video

    private func writeVideo(_ book: Book, to file: URL, progress: @Sendable (Double) async -> Void) async throws {
        let size = ExportTiming.pixelSize(of: book.shape.size, longestSide: 1920)
        let speed = book.speed.beatsPerSecond
        let frames = ExportTiming.videoFrames(holds: book.pages.map(\.hold), beatsPerSecond: speed)

        let writer = try AVAssetWriter(outputURL: file, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: Int(size.width), AVVideoHeightKey: Int(size.height),
            AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                                        AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                                        AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
        ])
        let receiver = writer.inputPixelBufferReceiver(for: input, pixelBufferAttributes: CVPixelBufferCreationAttributes(
            pixelFormatType: CVPixelFormatType(rawValue: kCVPixelFormatType_32BGRA),
            size: CVImageSize(width: Int(size.width), height: Int(size.height))))
        try writer.start()
        writer.startSession(atSourceTime: .zero)

        do {
            var last: (page: Int, buffer: CVReadOnlyPixelBuffer)?
            for (index, page) in frames.enumerated() {
                let buffer: CVReadOnlyPixelBuffer
                if let last, last.page == page {
                    buffer = last.buffer
                } else {
                    buffer = try Self.buffer(try await picture(book, page: page, size: size), from: receiver.pixelBufferPool)
                    last = (page, buffer)
                }
                try await receiver.append(buffer, with: CMTime(value: CMTimeValue(index), timescale: CMTimeScale(speed)))
                await progress(Double(index + 1) / Double(frames.count))
            }
        } catch {
            writer.cancelWriting()
            throw error
        }
        receiver.finish()
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(frames.count), timescale: CMTimeScale(speed)))
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? ExportError.notWritten }
    }

    private static func buffer(_ picture: CGImage, from pool: CVMutablePixelBuffer.Pool?) throws -> CVReadOnlyPixelBuffer {
        guard let pool else { throw ExportError.notWritten }
        let buffer = try pool.makeMutablePixelBuffer()
        let isDrawn = buffer.withUnsafeBuffer { buffer in
            CVPixelBufferLockBaseAddress(buffer, [])
            defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
            guard let context = CGContext(
                data: CVPixelBufferGetBaseAddress(buffer), width: CVPixelBufferGetWidth(buffer),
                height: CVPixelBufferGetHeight(buffer), bitsPerComponent: 8,
                bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
            else { return false }
            context.draw(picture, in: CGRect(x: 0, y: 0, width: context.width, height: context.height))
            return true
        }
        guard isDrawn else { throw ExportError.notWritten }
        return CVReadOnlyPixelBuffer(buffer)
    }
}
