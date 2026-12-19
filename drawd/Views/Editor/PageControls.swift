import SwiftUI

/// Play, the strip of pages, and Next. A row, or a column when there is more height.
struct PageControls: View {
    var model: EditorViewModel

    var body: some View {
        GeometryReader { proxy in
            let axis: Axis = proxy.size.width > proxy.size.height ? .horizontal : .vertical
            let stack = axis == .horizontal ? AnyLayout(HStackLayout(spacing: 4)) : AnyLayout(VStackLayout(spacing: 4))
            stack {
                button("Play", "play.fill", id: "play", isOn: model.playback.isPlaying) { model.togglePlayback() }
                    .disabled(model.book.pages.count < 2)
                // A new strip for each direction. A scroll view keeps the bounce of the direction it
                // was made with, so after a fold the old one moves sideways.
                PageStrip(model: model, axis: axis).id(axis)
                next(axis)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .background(Color(.secondarySystemBackground))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("controls")
    }

    /// The plus shows that there is no next page yet, and that the tap makes one.
    @ViewBuilder private func next(_ axis: Axis) -> some View {
        let isNew = model.nextFlip == .addPage
        button(isNew ? "Add Page" : "Next Page",
               isNew ? "plus" : axis == .horizontal ? "chevron.forward" : "chevron.down", id: "next") { model.next() }
            .disabled(model.nextFlip == .stay)
    }

    private func button(_ title: LocalizedStringKey, _ symbol: String, id: String, isOn: Bool = false,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(isOn ? "Stop" : title, systemImage: isOn ? "stop.fill" : symbol)
                .labelStyle(.iconOnly)
                .font(.title2.weight(.semibold))
                .frame(width: 56, height: 56)
                .contentShape(.rect)
        }
        .accessibilityIdentifier(id)
    }
}
