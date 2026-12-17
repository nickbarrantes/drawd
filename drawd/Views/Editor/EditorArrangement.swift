import SwiftUI

/// Places the page and the controls, clear of the fold.
///
/// Both are always the same two views, so a fold or a rotation moves them and never rebuilds
/// them. Do not put an `if` around either one.
struct EditorArrangement<Page: View, Controls: View>: View {
    @ViewBuilder var page: Page
    @ViewBuilder var controls: Controls

    var body: some View {
        GeometryReader { proxy in
            let layout = EditorLayout.make(
                in: CGRect(origin: .zero, size: proxy.size),
                fold: proxy.reservedRegions(kind: .division).first(where: \.isActive)?.frame)
            PartPlacement(layout: layout) {
                page
                controls
            }
        }
        // The page must not move when the system makes room for a keyboard.
        .ignoresSafeArea(.keyboard)
    }
}

private struct PartPlacement: Layout {
    var layout: EditorLayout

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, [layout.page, layout.controls]) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          anchor: .topLeading,
                          proposal: ProposedViewSize(frame.size))
        }
    }
}
