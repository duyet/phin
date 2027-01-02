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
        /// What all threads of the app used for one frame.
        var used: [Double] = []
        var step: [Double] = []
        var sound: [Double] = []
        var haptics: [Double] = []
        var ground: [Double] = []
        var ink: [Double] = []
        var icons: [Double] = []
        /// The middle of `used` for each turn of this way of drawing.
        var turns: [Double] = []
        var turn: [Double] = []

        mutating func endTurn() {
            if turn.count > 20 { turns.append(turn.sorted()[turn.count / 2]) }
            turn = []
        }
    }

    private struct Key: Hashable, Comparable {
        var scene: String
        /// How the picture is drawn, "now" or "before".
        var way: String
        static func < (a: Key, b: Key) -> Bool { (a.scene, a.way) < (b.scene, b.way) }
    }

    /// Keeps the times of several cups together, until `closed`.
    var keepsCups = false

    private var key = Key(scene: "", way: "now")
    private var tracks: [Key: Track] = [:]
    /// Frames to leave out after the way of drawing was changed.
    private var settling = 0

    private var awake: CFTimeInterval?
    private var busy: CFTimeInterval = 0
    private var used: Double = 0
    private var observer: CFRunLoopObserver?
    /// Time in the game, and in drawing, since the last frame.
    private var inStep: Double = 0
    private var inDrawing: Double = 0

    private var openedAt: CFTimeInterval?
    private var opening = ""

    static func note(_ words: String) {
        Logger(subsystem: "net.duyet.phin", category: "frames").notice("\(words, privacy: .public)")
    }

    static var now: CFTimeInterval { CACurrentMediaTime() }
    static func ms(since start: CFTimeInterval) -> Double { (CACurrentMediaTime() - start) * 1000 }

    // MARK: Launch

    /// When the system started this process, on the clock of `now`.
    private static let born: CFTimeInterval = {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var name: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&name, 4, &info, &size, nil, 0) == 0 else { return Meter.now }
        let start = info.kp_proc.p_un.__p_starttime
        return Meter.now - (Date.now.timeIntervalSince1970 - Double(start.tv_sec) - Double(start.tv_usec) / 1e6)
    }()
    private var launched: CFTimeInterval?

    /// The first line of the app.
    func launching() {
        MainThreadWatch.shared.start()
        launched = Self.now
        reached("the app begins")
    }

    func reached(_ moment: String) {
        Self.note(String(format: "launch: %.0f ms after the process started, ", Self.ms(since: Self.born)) + moment)
    }

    /// A cup can be made for the first time.
    func launchEnded() {
        guard let launched else { return }
        reached("a cup can be made")
        MainThreadWatch.shared.explain("launch: the main thread until a cup can be made", from: launched)
        self.launched = nil
    }

    // MARK: A cup

    func opened(at start: CFTimeInterval, sound: Double, haptics: Double) {
        openedAt = start
        opening = String(format: "sound %.1f, haptics %.1f", sound, haptics)
        watchMainThread()
    }

    /// The clock starts, or goes on after a pause.
    func began() {
        busy = 0
        inStep = 0
        inDrawing = 0
        used = Self.processTime
        awake = Self.now
    }

    func closed() {
        report()
        key.scene = ""
        openedAt = nil
    }

    /// Called once for each frame, before the game moves. `gap` is in seconds.
    func frame(gap: CFTimeInterval, at now: CFTimeInterval) {
        if let awake { busy += now - awake }
        awake = now
        let usedNow = Self.processTime
        if gap > 1 {
            MainThreadWatch.shared.explain(String(
                format: "stall in %@: game %.0f ms, drawing %.0f ms, main thread awake %.0f ms, all threads used %.0f ms",
                key.scene, inStep, inDrawing, busy * 1000, usedNow - used
            ), from: now - gap, to: now)
        }
        if settling > 0 {
            settling -= 1
        } else {
            tracks[key, default: Track()].gaps.append(gap * 1000)
            tracks[key, default: Track()].busy.append(busy * 1000)
            tracks[key, default: Track()].used.append(usedNow - used)
            tracks[key, default: Track()].turn.append(usedNow - used)
        }
        used = usedNow
        busy = 0
        inStep = 0
        inDrawing = 0
    }

    func stepped(_ time: Double, sound: Double, haptics: Double, scene: String, way: String) {
        let next = Key(scene: scene, way: way)
        if next != key {
            tracks[key]?.endTurn()
            if next.scene != key.scene, !keepsCups { report() }
            if next.way != key.way { settling = 4 }
            key = next
        }
        inStep += time
        guard settling == 0 else { return }
        tracks[key, default: Track()].step.append(time)
        tracks[key, default: Track()].sound.append(sound)
        tracks[key, default: Track()].haptics.append(haptics)
    }

    func drewGround(since start: CFTimeInterval) {
        let time = Self.ms(since: start)
        inDrawing += time
        tracks[key, default: Track()].ground.append(time)
    }

    func drewInk(since start: CFTimeInterval) {
        let time = Self.ms(since: start)
        inDrawing += time
        if let openedAt {
            Self.note(opening + String(format: ", picture drawn %.0f ms after the tap, in %.1f ms", Self.ms(since: openedAt), time))
            self.openedAt = nil
        }
        if settling == 0 { tracks[key, default: Track()].ink.append(time) }
    }

    func drewIcon(since start: CFTimeInterval) {
        let time = Self.ms(since: start)
        inDrawing += time
        tracks[key, default: Track()].icons.append(time)
    }

    // MARK: Words

    private func report() {
        defer { tracks = [:] }
        tracks[key]?.endTurn()
        for (key, track) in tracks.sorted(by: { $0.key < $1.key }) where !key.scene.isEmpty && track.gaps.count > 1 {
            let seconds = track.gaps.reduce(0, +) / 1000
            var words = "drawing \(key.scene) \(key.way): \(track.gaps.count) frames"
            words += String(format: " at %.0f a second, %d late", Double(track.gaps.count) / seconds, track.gaps.filter { $0 > 25 }.count)
            words += "; gap \(spread(track.gaps)); main thread \(spread(track.busy)); all threads \(spread(track.used))"
            words += "; step \(spread(track.step)), of it sound \(spread(track.sound)) and haptics \(spread(track.haptics))"
            words += "; ink \(spread(track.ink)), first \(String(format: "%.1f", track.ink.first ?? 0))"
            words += "; ground \(track.ground.count) times \(spread(track.ground))"
            words += "; icons \(track.icons.count) times, \(String(format: "%.1f", track.icons.reduce(0, +))) in all"
            Self.note(words)
        }
        for (key, now) in tracks.sorted(by: { $0.key < $1.key }) where key.way == "now" {
            guard let before = tracks[Key(scene: key.scene, way: "before")] else { continue }
            let pairs = Array(zip(now.turns, before.turns))
            guard !pairs.isEmpty else { continue }
            let change = pairs.map { $0 - $1 }.sorted()[pairs.count / 2]
            Self.note(String(
                format: "two sheets against one in %@: less work in %d of %d turns, %+.2f ms a frame in the middle one",
                key.scene, pairs.filter { $0 < $1 }.count, pairs.count, change
            ))
        }
    }

    private func spread(_ times: [Double]) -> String {
        guard !times.isEmpty else { return "none" }
        let sorted = times.sorted()
        let last = sorted.count - 1
        return String(format: "%.1f/%.1f/%.1f", sorted[last / 2], sorted[last * 95 / 100], sorted[last])
    }

    private static var processTime: Double { Double(clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)) / 1e6 }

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
