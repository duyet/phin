#if DEBUG
import OSLog
import QuartzCore

/// Times the hot paths and writes one line for each drawing of a cup. CI prints these lines.
/// Every time is in milliseconds: the middle one, the 95th of a hundred, and the worst.
/// Only the main thread uses it, apart from `note`.
final class Meter {
    static let shared = Meter()

    private struct Track {
        var gaps: [Double] = []
        var busy: [Double] = []
        var step: [Double] = []
        var ground: [Double] = []
        var ink: [Double] = []
        var icons: [Double] = []
    }

    private var scene = ""
    /// By the way that the picture is drawn, "now" or "before".
    private var tracks: [String: Track] = [:]
    private var way = "now"
    /// Frames to leave out after the way of drawing was changed.
    private var settling = 0

    private var awake: CFTimeInterval?
    private var busy: CFTimeInterval = 0
    private var observer: CFRunLoopObserver?

    private var openedAt: CFTimeInterval?
    private var opening = ""

    static func note(_ words: String) {
        Logger(subsystem: "net.duyet.phin", category: "frames").notice("\(words, privacy: .public)")
    }

    static var now: CFTimeInterval { CACurrentMediaTime() }
    static func ms(since start: CFTimeInterval) -> Double { (CACurrentMediaTime() - start) * 1000 }

    // MARK: A cup

    func opened(at start: CFTimeInterval, sound: Double, haptics: Double) {
        openedAt = start
        opening = String(format: "sound %.1f, haptics %.1f", sound, haptics)
        watchMainThread()
    }

    /// The clock starts, or goes on after a pause.
    func began() {
        busy = 0
        awake = Self.now
    }

    func closed() {
        report()
        scene = ""
        openedAt = nil
    }

    /// Called once for each frame, before the game moves. `gap` is in seconds.
    func frame(gap: CFTimeInterval, at now: CFTimeInterval) {
        if let awake { busy += now - awake }
        awake = now
        if settling > 0 {
            settling -= 1
        } else {
            tracks[way, default: Track()].gaps.append(gap * 1000)
            tracks[way, default: Track()].busy.append(busy * 1000)
        }
        busy = 0
    }

    func stepped(_ time: Double, scene now: String, way nowWay: String) {
        if now != scene {
            report()
            scene = now
        }
        if nowWay != way {
            way = nowWay
            settling = 4
        }
        if settling == 0 { tracks[way, default: Track()].step.append(time) }
    }

    func drewGround(since start: CFTimeInterval) {
        tracks[way, default: Track()].ground.append(Self.ms(since: start))
    }

    func drewInk(since start: CFTimeInterval) {
        if let openedAt {
            Self.note(opening + String(format: ", picture drawn %.0f ms after the tap, in %.1f ms", Self.ms(since: openedAt), Self.ms(since: start)))
            self.openedAt = nil
        }
        if settling == 0 { tracks[way, default: Track()].ink.append(Self.ms(since: start)) }
    }

    func drewIcon(since start: CFTimeInterval) {
        tracks[way, default: Track()].icons.append(Self.ms(since: start))
    }

    // MARK: Words

    private func report() {
        defer { tracks = [:] }
        guard !scene.isEmpty else { return }
        for (way, track) in tracks.sorted(by: { $0.key < $1.key }) where track.gaps.count > 1 {
            let seconds = track.gaps.reduce(0, +) / 1000
            var words = "drawing \(scene) \(way): \(track.gaps.count) frames"
            words += String(format: " at %.0f a second, %d late", Double(track.gaps.count) / seconds, track.gaps.filter { $0 > 25 }.count)
            words += "; gap \(spread(track.gaps)); main thread \(spread(track.busy)); step \(spread(track.step))"
            words += "; ink \(spread(track.ink)), first \(String(format: "%.1f", track.ink.first ?? 0))"
            words += "; ground \(track.ground.count) times \(spread(track.ground))"
            words += "; icons \(track.icons.count) times, \(String(format: "%.1f", track.icons.reduce(0, +))) in all"
            Self.note(words)
        }
    }

    private func spread(_ times: [Double]) -> String {
        guard !times.isEmpty else { return "none" }
        let sorted = times.sorted()
        let last = sorted.count - 1
        return String(format: "%.1f/%.1f/%.1f", sorted[last / 2], sorted[last * 95 / 100], sorted[last])
    }

    /// Adds up the time that the main thread is awake: the game, SwiftUI, and whatever else
    /// runs there, such as the questions of a UI test.
    private func watchMainThread() {
        guard observer == nil else { return }
        let moments: CFRunLoopActivity = [.afterWaiting, .beforeWaiting]
        // Last of all, so that the work of drawing at the end of a turn is counted.
        let observer = CFRunLoopObserverCreateWithHandler(nil, moments.rawValue, true, CFIndex.max) { [weak self] _, moment in
            guard let self else { return }
            let now = CACurrentMediaTime()
            if moment == .beforeWaiting {
                if let awake = self.awake { self.busy += now - awake }
                self.awake = nil
            } else if self.awake == nil {
                self.awake = now
            }
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
        self.observer = observer
    }
}
#endif
