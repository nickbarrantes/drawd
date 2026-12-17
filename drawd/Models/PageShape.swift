import CoreGraphics

/// The shape of every page in a book. The size is in page points, the units of a stroke.
nonisolated enum PageShape: String, Codable, CaseIterable, Sendable {
    case wide, square, tall

    var size: CGSize {
        switch self {
        case .wide: CGSize(width: 1024, height: 768)
        case .square: CGSize(width: 1024, height: 1024)
        case .tall: CGSize(width: 768, height: 1024)
        }
    }
}
