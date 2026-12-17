import SwiftUI

struct EditorView: View {
    @State private var model: EditorViewModel
    @State private var isInkShown = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.preferredPencilDoubleTapAction) private var doubleTapAction
    @Environment(\.preferredPencilSqueezeAction) private var squeezeAction

    init(services: AppServices) {
        _model = State(initialValue: EditorViewModel(services: services))
    }

    var body: some View {
        NavigationStack {
            EditorArrangement {
                FlipCanvas(model: model)
            } controls: {
                Color(.secondarySystemBackground)
                    .accessibilityIdentifier("controls")
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { EditorToolbar(model: model, isInkShown: $isInkShown) }
        }
        .onPencilDoubleTap { _ in model.tools.perform(PencilToolSwitch(doubleTapAction)) }
        .onPencilSqueeze { phase in
            if case .ended = phase { model.tools.perform(PencilToolSwitch(squeezeAction)) }
        }
        .onChange(of: scenePhase, initial: true) {
            model.tools.systemSettingChanged(pencilOnly: UIPencilInteraction.prefersPencilOnlyDrawing)
        }
    }
}

#Preview {
    EditorView(services: AppServices(preferences: MemoryPreferenceStore()))
}
