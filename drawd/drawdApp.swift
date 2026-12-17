import SwiftUI

@main
struct drawdApp: App {
    private let services = AppServices()

    var body: some Scene {
        WindowGroup {
            EditorView(services: services)
        }
    }
}
