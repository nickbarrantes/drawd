import Foundation

/// What the app remembers about how a person works. Not about any one book.
nonisolated struct Preferences: Equatable, Codable, Sendable {
    var tools = ToolSettings()
    var fingerChoice: Bool?
    var pencilSeen = false
}

protocol PreferenceStore: AnyObject {
    var preferences: Preferences { get set }
}

final class DefaultsPreferenceStore: PreferenceStore {
    private static let key = "preferences"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var preferences: Preferences {
        get {
            defaults.data(forKey: Self.key)
                .flatMap { try? JSONDecoder().decode(Preferences.self, from: $0) } ?? Preferences()
        }
        set {
            defaults.set(try? JSONEncoder().encode(newValue), forKey: Self.key)
        }
    }
}

final class MemoryPreferenceStore: PreferenceStore {
    var preferences = Preferences()
}
