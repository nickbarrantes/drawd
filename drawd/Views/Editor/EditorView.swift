import SwiftUI

/// One open book.
struct EditorView: View {
    @State private var model: EditorViewModel
    @State private var isInkShown = false
    @State private var areLayersShown = false
    @State private var isWarningShown: Bool
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.preferredPencilDoubleTapAction) private var doubleTapAction
    @Environment(\.preferredPencilSqueezeAction) private var squeezeAction

    init(model: EditorViewModel) {
        _model = State(initialValue: model)
        _isWarningShown = State(initialValue: !model.book.unreadableDrawings.isEmpty)
    }

    var body: some View {
        NavigationStack {
            EditorArrangement {
                FlipCanvas(model: model)
                    .overlay(alignment: .top) { notice }
            } controls: {
                PageControls(model: model)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                EditorToolbar(model: model, isInkShown: $isInkShown, areLayersShown: $areLayersShown)
            }
        }
        .onPencilDoubleTap { _ in model.tools.perform(PencilToolSwitch(doubleTapAction)) }
        .onPencilSqueeze { phase in
            if case .ended = phase { model.tools.perform(PencilToolSwitch(squeezeAction)) }
        }
        .onChange(of: scenePhase, initial: true) {
            model.tools.systemSettingChanged(pencilOnly: UIPencilInteraction.prefersPencilOnlyDrawing)
            if scenePhase != .active { model.leaveForeground() }
        }
        .sheet(isPresented: Binding(get: { model.share.isOpen }, set: { if !$0 { model.share.close() } })) {
            ShareSheet(model: model.share)
        }
        .alert("Some Drawings Did Not Open", isPresented: $isWarningShown) {
        } message: {
            Text("\(model.book.unreadableDrawings.count) drawings are damaged, so their places look empty. drawd keeps the files.")
        }
        .alert("This Book Is Not Saved", isPresented: $model.isCloseBlocked) {
            Button("Keep It Open", role: .cancel) {}
            Button("Close Without Saving", role: .destructive) { model.closeWithoutSaving() }
        } message: {
            Text("Your device can be out of storage. Free some space, then close the book again.")
        }
    }

    @ViewBuilder private var notice: some View {
        if model.isSaveFailing {
            Notice(text: "Not saved. Your device can be out of storage.", symbol: "exclamationmark.triangle")
        } else if model.layer?.isVisible == false, !model.playback.isPlaying {
            Notice(text: "This layer is hidden.", symbol: "eye.slash")
        }
    }
}

private struct Notice: View {
    var text: LocalizedStringKey
    var symbol: String

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.callout)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.regularMaterial, in: .capsule)
            .padding(.top, 8)
            .allowsHitTesting(false)
    }
}

#Preview {
    EditorView(model: EditorViewModel(book: Book(), services: AppServices(preferences: MemoryPreferenceStore())))
}
