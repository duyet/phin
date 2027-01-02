#if DEBUG
import OSLog
import QuartzCore

/// Times the launch and each part of a cup, and writes them to the log. CI prints these lines.
/// Every time is in milliseconds. Only the main thread uses it, apart from `note`.
final class Meter {
    static let shared = Meter()

    private var scene = ""
    private var gaps: [Double] = []
    private var steps: [Double] = []
    /// Time in the game, and time that all threads had used, at the last frame.
    private var inStep: Double = 0
    private var used: Double = 0

    static func note(_ words: String) {
        Logger(subsystem: "net.duyet.phin", category: "frames").notice("\(words, privacy: .public)")
    }

    static var now: CFTimeInterval { CACurrentMediaTime() }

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
        guard launched != nil else { return }
        Self.note(String(format: "launch: %.0f ms after the process started, ", (Self.now - Self.born) * 1000) + moment)
    }

    /// A cup can be made for the first time.
    func launchEnded() {
        guard let launched else { return }
        reached("a cup can be made")
        MainThreadWatch.shared.explain("launch: the main thread until a cup can be made", from: launched)
        self.launched = nil
    }

    // MARK: A cup

    /// Called once for each frame, before the game moves. `gap` is in seconds.
    func frame(gap: CFTimeInterval) {
        let now = Self.now
        let usedNow = Double(clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)) / 1e6
        if gap > 1 {
            MainThreadWatch.shared.explain(
                String(format: "stall in %@: game %.0f ms, all threads used %.0f ms", scene, inStep, usedNow - used),
                from: now - gap
            )
        }
        gaps.append(gap * 1000)
        used = usedNow
        inStep = 0
    }

    func stepped(since start: CFTimeInterval, scene next: String) {
        if next != scene {
            report()
            scene = next
        }
        let time = (Self.now - start) * 1000
        steps.append(time)
        inStep += time
    }

    func closed() {
        report()
        scene = ""
    }

    private func report() {
        defer {
            gaps = []
            steps = []
        }
        guard !scene.isEmpty, gaps.count > 1 else { return }
        let rate = Double(gaps.count) * 1000 / gaps.reduce(0, +)
        Self.note(String(format: "%@: %d frames at %.0f a second, ", scene, gaps.count, rate)
            + "middle/95th of 100/worst: gap \(spread(gaps)), game \(spread(steps))")
    }

    private func spread(_ times: [Double]) -> String {
        guard !times.isEmpty else { return "none" }
        let sorted = times.sorted()
        let last = sorted.count - 1
        return String(format: "%.1f/%.1f/%.1f", sorted[last / 2], sorted[last * 95 / 100], sorted[last])
    }
}
#endif
