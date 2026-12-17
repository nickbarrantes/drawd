import Foundation

/// Says when the canvas has reported every stroke it is going to report.
///
/// PencilKit can report a stroke after the tool lifts, because "pressure data is delayed from
/// touch data", and reports nothing "if the drawing interaction is cancelled"
/// (PKCanvasView.h). So the canvas waits for the report, but not for long.
nonisolated struct CanvasSettling: Equatable, Sendable {
    static let timeout: TimeInterval = 0.25

    private enum Phase: Equatable {
        case idle
        case toolDown
        case waiting(until: TimeInterval)
    }

    private var phase = Phase.idle

    mutating func toolBegan() {
        phase = .toolDown
    }

    /// Call this for a tool that lifts and for one that is cancelled. A second call for the
    /// same stroke does nothing.
    mutating func toolEnded(at now: TimeInterval) {
        guard phase == .toolDown else { return }
        phase = .waiting(until: now + Self.timeout)
    }

    /// A report during a stroke belongs to an earlier stroke, so the tool stays down.
    mutating func drawingChanged() {
        if case .waiting = phase { phase = .idle }
    }

    func isSettled(at now: TimeInterval) -> Bool {
        switch phase {
        case .idle: true
        case .toolDown: false
        case .waiting(let end): now >= end
        }
    }

    /// When the wait ends. Nil when there is no wait, or no known end to it.
    var deadline: TimeInterval? {
        if case .waiting(let end) = phase { end } else { nil }
    }
}
