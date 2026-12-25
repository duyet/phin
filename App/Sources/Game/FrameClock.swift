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
        // A long pause, such as a phone call, must not turn into one huge step.
        onFrame?(CGFloat(min(0.05, now - last)))
    }
}
