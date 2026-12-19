import SwiftUI

@main
struct drawdApp: App {
    private let services = AppServices()

    var body: some Scene {
        WindowGroup {
            RootView(services: services)
        }
    }
}
