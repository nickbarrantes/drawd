import Foundation

/// Which page shows at a time. Playback loops, and skips pages if the screen is late.
nonisolated struct PlaybackClock: Sendable {
    private let ends: [Int]
    private let firstBeat: Int
    private let beatsPerSecond: Int

    /// - Parameter start: the index of the page that shows first.
    init(holds: [Int], beatsPerSecond: Int, start: Int) {
        var total = 0
        ends = holds.map { hold in
            total += max(hold, 1)
            return total
        }
        firstBeat = start > 0 && start <= ends.count ? ends[start - 1] : 0
        self.beatsPerSecond = beatsPerSecond
    }

    func page(at elapsed: TimeInterval) -> Int {
        guard let total = ends.last else { return 0 }
        // A time that is a hair before a beat is on the beat.
        let beat = (firstBeat + Int(max(elapsed, 0) * Double(beatsPerSecond) + 1e-6)) % total
        return ends.firstIndex { beat < $0 } ?? 0
    }
}
