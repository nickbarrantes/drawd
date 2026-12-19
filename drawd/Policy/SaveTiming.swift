import Foundation

/// When a changed book saves: soon after the last change, and not much later than the first.
nonisolated struct SaveTiming: Equatable, Sendable {
    static let quiet: TimeInterval = 1
    static let longest: TimeInterval = 10

    private var firstChange: TimeInterval?
    private var lastChange: TimeInterval?

    mutating func changed(at now: TimeInterval) {
        firstChange = firstChange ?? now
        lastChange = now
    }

    mutating func saved() {
        self = SaveTiming()
    }

    /// Nil when there is nothing to save.
    var due: TimeInterval? {
        guard let firstChange, let lastChange else { return nil }
        return min(lastChange + Self.quiet, firstChange + Self.longest)
    }
}
