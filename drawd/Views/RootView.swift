import SwiftUI

/// The shelf, or the open book. The book is not pushed on a navigation stack, because the
/// swipe back would take strokes from the page.
struct RootView: View {
    @State private var shelf: ShelfViewModel

    init(services: AppServices) {
        _shelf = State(initialValue: ShelfViewModel(services: services))
    }

    var body: some View {
        ZStack {
            if let editor = shelf.editor {
                EditorView(model: editor)
                    .id(ObjectIdentifier(editor))
                    .transition(.opacity)
            } else if shelf.isReady {
                ShelfView(model: shelf)
                    .transition(.opacity)
            }
        }
        .animation(.default, value: shelf.editor == nil)
        .task { await shelf.start() }
    }
}
