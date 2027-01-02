import UIKit

/// Calls back once per screen refresh with the time since the last one.
@MainActor
final class FrameClock: NSObject {
    var onFrame: ((CGFloat) -> Void)?
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0

    func start() {
        guard link == nil else { return }
        last = 0
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        // Slow coffee does not need 120 frames a second, and the battery lasts longer.
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        defer { last = now }
        guard last > 0 else { return }
        #if DEBUG
        Meter.shared.frame(gap: now - last)
        #endif
        // A long pause, such as a phone call, must not turn into one huge leap. A slow
        // frame is made up in small steps, so that the game keeps time on any device.
        let elapsed = min(0.25, now - last)
        let steps = max(1, (elapsed / 0.05).rounded(.up))
        for _ in 0..<Int(steps) { onFrame?(CGFloat(elapsed / steps)) }
    }
}
