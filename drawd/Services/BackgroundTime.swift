import UIKit

/// Asks the system for time to finish work after the app leaves the screen.
protocol BackgroundTime: AnyObject {
    func finish(_ work: @escaping () async -> Void)
}

final class SystemBackgroundTime: BackgroundTime {
    func finish(_ work: @escaping () async -> Void) {
        let application = UIApplication.shared
        var id = UIBackgroundTaskIdentifier.invalid
        func end() {
            guard id != .invalid else { return }
            application.endBackgroundTask(id)
            id = .invalid
        }
        id = application.beginBackgroundTask(withName: "save") { end() }
        Task {
            await work()
            end()
        }
    }
}
