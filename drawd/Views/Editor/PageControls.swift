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
                PageStrip(model: model, axis: axis)
                button("Next Page", axis == .horizontal ? "chevron.forward" : "chevron.down", id: "next") { model.next() }
                    .disabled(!model.canGoNext)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .background(Color(.secondarySystemBackground))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("controls")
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
