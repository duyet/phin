import OSLog
import UIKit

/// Calls back once per screen refresh with the time since the last one, then asks for the
/// picture. The game and the picture keep one time, so nothing is drawn twice or late.
@MainActor
final class FrameClock: NSObject {
    var onFrame: ((CGFloat) -> Void)?
    var onPicture: (() -> Void)?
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

    #if DEBUG
    private var frames = 0
    private var spent: CFTimeInterval = 0
    private var slowest: CFTimeInterval = 0

    /// Notes how smooth the last five seconds were. CI prints these lines.
    private func measure(_ gap: CFTimeInterval) {
        frames += 1
        spent += gap
        slowest = max(slowest, gap)
        guard spent >= 5 else { return }
        let words = String(format: "%.0f frames a second, slowest %.0f ms", Double(frames) / spent, slowest * 1000)
        Logger(subsystem: "net.duyet.phin", category: "frames").notice("\(words, privacy: .public)")
        frames = 0
        spent = 0
        slowest = 0
    }
    #endif

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        defer { last = now }
        guard last > 0 else {
            #if DEBUG
            Meter.shared.began()
            #endif
            return
        }
        // A long pause, such as a phone call, must not turn into one huge leap. A slow
        // frame is made up in small steps, so that the game keeps time on any device.
        #if DEBUG
        Meter.shared.frame(gap: now - last, at: Meter.now)
        #endif
        let elapsed = min(0.25, now - last)
        let steps = max(1, (elapsed / 0.05).rounded(.up))
        for _ in 0..<Int(steps) { onFrame?(CGFloat(elapsed / steps)) }
        onPicture?()
        #if DEBUG
        measure(now - last)
        #endif
    }
}
