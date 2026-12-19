import SwiftUI

/// Shows how far the file is, then the system share sheet.
struct ShareSheet: View {
    var model: ShareViewModel

    var body: some View {
        switch model.state {
        case .ready(let file):
            SystemShareSheet(file: file)
                .ignoresSafeArea()
                .presentationDetents([.medium, .large])
        case .failed:
            ContentUnavailableView {
                Label("That Did Not Work", systemImage: "exclamationmark.triangle")
            } description: {
                Text("Check that your device has free storage.")
            } actions: {
                Button("Close") { model.close() }
            }
            .presentationDetents([.medium])
        case .idle, .writing:
            VStack(spacing: 20) {
                ProgressView(value: progress) { Text("Making the file…") }
                Button("Cancel", role: .cancel) { model.close() }
            }
            .padding(32)
            .presentationDetents([.height(180)])
            .interactiveDismissDisabled()
        }
    }

    private var progress: Double {
        if case .writing(let part) = model.state { part } else { 0 }
    }
}

private struct SystemShareSheet: UIViewControllerRepresentable {
    var file: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [file], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
