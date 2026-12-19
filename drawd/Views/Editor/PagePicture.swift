import SwiftUI

/// Drawings on white paper, small.
struct PagePicture: View {
    var renderer: any PageRendering
    /// Bottom first. No empty ones.
    var cels: [Cel]
    var page: CGSize
    var size: CGSize
    var isOpen: Bool

    @State private var picture: CGImage?
    @Environment(\.displayScale) private var scale

    var body: some View {
        ZStack {
            Color.white
            if let picture, !cels.isEmpty {
                Image(decorative: picture, scale: scale).resizable()
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(.rect(cornerRadius: 5))
        .overlay {
            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(isOpen ? AnyShapeStyle(.tint) : AnyShapeStyle(.gray.opacity(0.4)), lineWidth: isOpen ? 3 : 1)
        }
        .task(id: cels.map(\.revision)) {
            guard !cels.isEmpty else { return }
            let pixels = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
            if let picture = await renderer.picture(of: cels, page: page, size: pixels, cached: true), !Task.isCancelled {
                self.picture = picture
            }
        }
    }
}
