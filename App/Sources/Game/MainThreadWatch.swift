#if DEBUG
import Foundation

/// Looks at what the main thread is doing a hundred times a second, and can then say what
/// it did between two moments: launch, or a gap in which no frame was drawn.
/// The stacks are only read on arm64, which is every phone and the simulators that CI uses.
final class MainThreadWatch: @unchecked Sendable {
    static let shared = MainThreadWatch()

    private static let pause: useconds_t = 10_000
    private static let depth = 160
    /// Forty seconds, which is longer than any stall seen so far.
    private static let room = 4096

    private struct Question {
        let title: String
        let from: CFTimeInterval
        let to: CFTimeInterval
    }

    private struct Place {
        let image: String
        let symbol: String
    }

    private let lock = NSLock()
    private var questions: [Question] = []
    private var isStarted = false

    // Only the watching thread uses these.
    private let frames = UnsafeMutablePointer<UInt>.allocate(capacity: room * depth)
    private let counts = UnsafeMutablePointer<Int>.allocate(capacity: room)
    private let times = UnsafeMutablePointer<CFTimeInterval>.allocate(capacity: room)
    private var places: [UInt: Place] = [:]

    /// Call it on the main thread.
    func start() {
        guard !isStarted else { return }
        isStarted = true
        let port = pthread_mach_thread_np(pthread_self())
        let top = UInt(bitPattern: pthread_get_stackaddr_np(pthread_self()))
        let bottom = top - UInt(pthread_get_stacksize_np(pthread_self()))
        let thread = Thread { [self] in watch(port, bottom: bottom, top: top) }
        thread.name = "main thread watch"
        thread.qualityOfService = .userInteractive
        thread.start()
    }

    /// Writes what the main thread did between two moments to the log.
    func explain(_ title: String, from: CFTimeInterval, to: CFTimeInterval = Meter.now) {
        lock.withLock { questions.append(Question(title: title, from: from, to: to)) }
    }

    private func watch(_ port: thread_act_t, bottom: UInt, top: UInt) {
        var taken = 0
        while true {
            let slot = taken % Self.room
            times[slot] = Meter.now
            counts[slot] = Self.look(port, bottom, top, frames + slot * Self.depth)
            taken += 1
            let asked = lock.withLock {
                defer { questions = [] }
                return questions
            }
            for question in asked { answer(question, taken) }
            usleep(Self.pause)
        }
    }

    /// Writes the addresses of the calls, the innermost first. The main thread stands still
    /// meanwhile and may hold any lock, so nothing here may allocate or wait.
    private static func look(_ port: thread_act_t, _ bottom: UInt, _ top: UInt, _ out: UnsafeMutablePointer<UInt>) -> Int {
        #if arch(arm64)
        var state = arm_thread_state64_t()
        let size = MemoryLayout<arm_thread_state64_t>.size / MemoryLayout<natural_t>.size
        var count = mach_msg_type_number_t(size)
        guard thread_suspend(port) == KERN_SUCCESS else { return 0 }
        let result = withUnsafeMutablePointer(to: &state) { pointer in
            pointer.withMemoryRebound(to: natural_t.self, capacity: size) { thread_get_state(port, 6, $0, &count) }
        }
        var found = 0
        if result == KERN_SUCCESS {
            // The top bits can hold a signature.
            let mask: UInt = 0x0000_7FFF_FFFF_FFFF
            out[0] = UInt(state.__pc) & mask
            found = 1
            var frame = UInt(state.__fp)
            while found < depth, frame >= bottom, frame <= top - 16, frame % 8 == 0 {
                guard let pair = UnsafePointer<UInt>(bitPattern: frame) else { break }
                let back = pair[1] & mask
                if back == 0 { break }
                out[found] = back
                found += 1
                let next = pair[0]
                if next <= frame { break }
                frame = next
            }
        }
        thread_resume(port)
        return found
        #else
        return 0
        #endif
    }

    // MARK: Words

    private func answer(_ question: Question, _ taken: Int) {
        var stacks: [[Place]] = []
        var looks = 0
        for index in max(0, taken - Self.room)..<taken {
            let slot = index % Self.room
            guard times[slot] >= question.from, times[slot] <= question.to else { continue }
            looks += 1
            let first = frames + slot * Self.depth
            let stack = (0..<counts[slot]).map { place(first[$0]) }
            if !stack.isEmpty { stacks.append(stack) }
        }
        let time = (question.to - question.from) * 1000
        var words = String(format: "%@, %.0f ms, looked %d times (%.0f if nothing else held this process up): ",
                           question.title, time, looks, time / (Double(Self.pause) / 1000))
        guard !stacks.isEmpty else { return Meter.note(words + "no stacks") }

        var causes: [String: Int] = [:]
        for stack in stacks { causes[Self.cause(stack), default: 0] += 1 }
        words += causes.sorted { $0.value > $1.value }
            .map { String(format: "%@ %.0f%%", $0.key, Double($0.value) * 100 / Double(stacks.count)) }
            .joined(separator: ", ")
        Meter.note(words)

        for cause in causes.sorted(by: { $0.value > $1.value }).prefix(4) where cause.key != "idle" {
            let path = Self.commonPath(stacks.filter { Self.cause($0) == cause.key })
            Meter.note("  \(cause.key), mostly in: " + path.suffix(12).joined(separator: " > "))
        }
    }

    /// The path from the outermost call inwards that most of the stacks share.
    private static func commonPath(_ stacks: [[Place]]) -> [String] {
        var left = stacks.map { Array($0.reversed()) }
        let enough = max(1, stacks.count * 3 / 10)
        var path: [String] = []
        var level = 0
        while true {
            left = left.filter { $0.count > level }
            let names = Dictionary(grouping: left) { "\($0[level].image):\($0[level].symbol.prefix(70))" }
            guard let most = names.max(by: { $0.value.count < $1.value.count }), most.value.count >= enough else { return path }
            // A call that goes round and round is named once.
            if path.last != most.key { path.append(most.key) }
            level += 1
            left = most.value
        }
    }

    private static func cause(_ stack: [Place]) -> String {
        if stack.prefix(6).contains(where: { $0.symbol.hasPrefix("__CFRunLoopServiceMachPort") }) { return "idle" }
        let images = stack.map(\.image)
        // UIKit loads its accessibility parts at launch when a test, or VoiceOver, wants them.
        if stack.contains(where: { $0.symbol.contains("_accessibilityInit") || $0.symbol.contains("_accessibilityBundle") }) {
            return "accessibility"
        }
        func inside(_ parts: String...) -> Bool { images.contains { image in parts.contains { image.contains($0) } } }
        if inside("XCT", "Accessibility", "AXRuntime", "axbundle") { return "accessibility" }
        if inside("AVFAudio", "AudioToolbox", "AudioSession", "MediaToolbox") { return "sound" }
        if inside("CoreHaptics") { return "haptics" }
        // The innermost of these is the one that did the work.
        let owners = [
            "RenderBox": "RenderBox", "CoreText": "fonts", "libFontParser.dylib": "fonts", "TextLayoutUI": "fonts",
            "Phin": "Phin", "Phin.debug.dylib": "Phin", "SwiftUI": "SwiftUI", "SwiftUICore": "SwiftUI",
            "AttributeGraph": "SwiftUI", "QuartzCore": "QuartzCore", "UIKitCore": "UIKit", "dyld": "loading",
        ]
        return images.lazy.compactMap { owners[$0] }.first ?? "other"
    }

    private func place(_ address: UInt) -> Place {
        if let known = places[address] { return known }
        var info = Dl_info()
        var place = Place(image: "?", symbol: String(address, radix: 16))
        if dladdr(UnsafeRawPointer(bitPattern: address), &info) != 0 {
            let image = info.dli_fname.map { (String(cString: $0) as NSString).lastPathComponent } ?? "?"
            place = Place(image: image, symbol: info.dli_sname.map { String(cString: $0) } ?? "?")
        }
        places[address] = place
        return place
    }
}
#endif
