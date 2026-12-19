import QuartzCore

/// Reports the time since it started, once for each screen update.
protocol PlaybackTicking: AnyObject {
    func start(_ onTick: @escaping (TimeInterval) -> Void)
    func stop()
}

final class DisplayLinkTicker: NSObject, PlaybackTicking {
    private var link: CADisplayLink?
    private var startTime: CFTimeInterval?
    private var onTick: (TimeInterval) -> Void = { _ in }

    func start(_ onTick: @escaping (TimeInterval) -> Void) {
        stop()
        self.onTick = onTick
        let link = CADisplayLink(target: self, selector: #selector(tick))
        // The fastest book changes 24 times a second.
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 24, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
        startTime = nil
        onTick = { _ in }
    }

    @objc private func tick(_ link: CADisplayLink) {
        let start = startTime ?? link.targetTimestamp
        startTime = start
        onTick(link.targetTimestamp - start)
    }
}
