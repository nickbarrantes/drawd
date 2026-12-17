import SwiftUI

struct EditorView: View {
    @State private var model = EditorViewModel()

    var body: some View {
        NavigationStack {
            EditorArrangement {
                FlipCanvas(model: model)
            } controls: {
                Color(.secondarySystemBackground)
                    .accessibilityIdentifier("controls")
            }
        }
    }
}

#Preview {
    EditorView()
}
