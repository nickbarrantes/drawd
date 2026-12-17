import SwiftUI

struct EditorView: View {
    var body: some View {
        NavigationStack {
            EditorArrangement {
                FlipCanvas()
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
