import AVFoundation

/// Plays the small sound files made by tools/make_sounds.py. It decides what should be
/// heard. `Speaker` makes it heard on a queue of its own, so a frame never waits for sound.
@MainActor
final class SoundPlayer {
    var isOn = true {
        didSet { if !isOn { halt() } else if isWanted { start() } }
    }
    var musicOn = true {
        didSet { if !musicOn { speaker.pauseMusic() } else if musicWanted { startMusic() } }
    }

    /// Called when a call or an alarm is over, for whatever else it stopped.
    var onInterruptionEnd: (() -> Void)?

    private var isWanted = false
    private var isRunning = false
    private var musicWanted = false
    private let speaker = Speaker()
    /// How loud each loop is now.
    private var levels: [String: Float] = [:]

    /// A call, an alarm or other music can come while the game stays on the screen,
    /// so waiting for the app to become active again is not enough.
    init() {
        let center = NotificationCenter.default
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            guard type == AVAudioSession.InterruptionType.ended.rawValue else { return }
            MainActor.assumeIsolated { self?.recover() }
        }
        center.addObserver(forName: AVAudioSession.silenceSecondaryAudioHintNotification, object: nil, queue: .main) { [weak self] note in
            let type = note.userInfo?[AVAudioSessionSilenceSecondaryAudioHintTypeKey] as? UInt
            let began = type == AVAudioSession.SilenceSecondaryAudioHintType.begin.rawValue
            MainActor.assumeIsolated { self?.otherAudio(began: began) }
        }
        speaker.load()
    }

    /// The system stopped the sound. Start again what was wanted.
    private func recover() {
        speaker.activate()
        if isWanted {
            isRunning = false
            start()
        }
        if musicWanted { startMusic() }
        onInterruptionEnd?()
    }

    /// The player's own music started or stopped.
    private func otherAudio(began: Bool) {
        if began {
            speaker.pauseMusic()
        } else if musicWanted {
            startMusic()
        }
    }

    func start() {
        isWanted = true
        guard isOn, !isRunning else { return }
        isRunning = true
        speaker.wake()
        set("street", to: 0.35)
    }

    /// The last sounds may ring out, unless the app is about to sleep.
    func stop(ringingOut: Bool = true) {
        isWanted = false
        halt(after: ringingOut ? 3 : 0.2)
    }

    private func halt(after delay: TimeInterval = 3) {
        isRunning = false
        for name in levels.keys { set(name, to: 0) }
        speaker.rest(after: delay)
    }

    func startMusic() {
        musicWanted = true
        if musicOn { speaker.playMusic() }
    }

    func stopMusic() {
        musicWanted = false
        speaker.pauseMusic()
    }

    /// The tune that caught drops play, one note at a time.
    private static let melody = [1, 3, 2, 4, 3, 5, 4, 6]

    func play(_ cue: Cue, fullness: Double, combo: Int) {
        switch cue {
        case .drop:
            // Drops ring a little higher as the glass fills.
            let low = Int(fullness * 3)
            play("drop\(min(6, low + Int.random(in: 1...3)))", volume: Float.random(in: 0.45...0.7))
        case .caught: play("note\(Self.melody[max(0, combo - 1) % Self.melody.count])", volume: 0.7)
        case .bubble: play("bubble\(Int.random(in: 1...3))", volume: Float.random(in: 0.12...0.3))
        case .metal: play("metal", volume: 0.6)
        case .metalSoft: play("metal-soft", volume: 0.5)
        case .reached: play("reached", volume: 0.5)
        case .ice: play("ice", volume: Float.random(in: 0.5...0.8))
        case .plop: play("plop", volume: 0.5)
        case .grain: play("grain", volume: Float.random(in: 0.15...0.3))
        case .served: play("served", volume: 0.6)
        }
    }

    /// A jar is chosen.
    func tap() { play("tap", volume: 0.4) }

    /// One bell for each star, then a flourish if a drink opened.
    func playResult(stars: Int, unlocked: Bool) {
        for star in 0..<min(3, stars) { play("star\(star + 1)", volume: 0.5, after: 0.25 + Double(star) * 0.22) }
        if unlocked { play("unlock", volume: 0.45, after: 0.45 + Double(stars) * 0.22) }
    }

    func setLoops(water: CGFloat, coffee: CGFloat, cream: CGFloat, stirring: CGFloat) {
        guard isRunning else { return }
        glide("water", to: water * 0.75)
        glide("coffee", to: coffee * 0.5)
        glide("cream", to: cream * 0.45)
        glide("stir", to: stirring * 0.5)
    }

    /// Glides, so that starting and stopping never clicks.
    private func glide(_ name: String, to goal: CGFloat) {
        let now = levels[name] ?? 0
        let next = now + (Float(goal) - now) * 0.3
        set(name, to: next < 0.002 ? 0 : next)
    }

    private func set(_ name: String, to level: Float) {
        guard levels[name] != level else { return }
        levels[name] = level
        speaker.setLoop(name, level)
    }

    private func play(_ name: String, volume: Float, after delay: TimeInterval = 0) {
        guard isRunning else { return }
        speaker.play(name, volume, after: delay)
    }
}

/// One audio engine that runs for as long as a cup is made. The sounds lie ready in memory,
/// so playing one hands a buffer to a voice that is already running. Everything happens
/// in order on one queue.
private final class Speaker: @unchecked Sendable {
    private static let shotNames = [
        "drop1", "drop2", "drop3", "drop4", "drop5", "drop6",
        "bubble1", "bubble2", "bubble3", "metal", "metal-soft", "reached", "ice", "plop", "grain", "served",
        "note1", "note2", "note3", "note4", "note5", "note6",
        "star1", "star2", "star3", "unlock", "tap",
    ]
    private static let loopNames = ["street", "water", "coffee", "cream", "stir"]

    private let queue = DispatchQueue(label: "net.duyet.phin.sound", qos: .userInitiated)
    private let engine = AVAudioEngine()
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    /// Voices take turns, so sounds can overlap. The longest sound is over before they come round.
    private var voices: [AVAudioPlayerNode] = []
    private var turn = 0
    private var loops: [String: AVAudioPlayerNode] = [:]
    private var levels: [String: Float] = [:]
    private var music: AVAudioPlayer?
    private var isWanted = false

    init() {
        // Headphones came or went: the engine has stopped and takes up the new output.
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { [weak self] _ in
            guard let self else { return }
            self.queue.async { if self.isWanted { self.startEngine() } }
        }
    }

    func load() {
        queue.async { [self] in
            // Ambient: obeys the silent switch and mixes with the player's own music.
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.ambient)
            try? session.setActive(true)
            if let url = Self.url("music") {
                music = try? AVAudioPlayer(contentsOf: url)
                music?.numberOfLoops = -1
                music?.volume = 0.4
                music?.prepareToPlay()
            }
            for name in Self.shotNames + Self.loopNames { buffers[name] = Self.read(name) }
            build()
            if !voices.isEmpty { engine.prepare() }
        }
    }

    func activate() {
        queue.async { try? AVAudioSession.sharedInstance().setActive(true) }
    }

    func wake() {
        queue.async { [self] in
            isWanted = true
            startEngine()
        }
    }

    func rest(after delay: TimeInterval) {
        queue.async { [self] in isWanted = false }
        queue.asyncAfter(deadline: .now() + delay) { [self] in
            if !isWanted, engine.isRunning { engine.pause() }
        }
    }

    func play(_ name: String, _ volume: Float, after delay: TimeInterval) {
        let work = DispatchWorkItem { [self] in
            guard engine.isRunning, let buffer = buffers[name], !voices.isEmpty else { return }
            let voice = voices[turn % voices.count]
            turn += 1
            voice.volume = volume
            voice.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        }
        if delay > 0 { queue.asyncAfter(deadline: .now() + delay, execute: work) } else { queue.async(execute: work) }
    }

    func setLoop(_ name: String, _ level: Float) {
        queue.async { [self] in
            levels[name] = level
            loops[name]?.volume = level
        }
    }

    func playMusic() {
        queue.async { [self] in
            // The player's own music comes first.
            if !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint { music?.play() }
        }
    }

    func pauseMusic() {
        queue.async { [self] in music?.pause() }
    }

    // MARK: On the queue

    private func startEngine() {
        guard !engine.isRunning else { return }
        build()
        guard !voices.isEmpty, (try? engine.start()) != nil else { return }
        for voice in voices {
            voice.stop()
            voice.play()
        }
        for (name, loop) in loops {
            guard let buffer = buffers[name] else { continue }
            loop.stop()
            loop.volume = levels[name] ?? 0
            loop.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
            loop.play()
        }
    }

    private func build() {
        guard voices.isEmpty else { return }
        // Without a working output the engine cannot be put together.
        guard engine.outputNode.outputFormat(forBus: 0).sampleRate > 0, let format = buffers["tap"]?.format else { return }
        func voice() -> AVAudioPlayerNode {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            return node
        }
        voices = (0..<16).map { _ in voice() }
        for name in Self.loopNames { loops[name] = voice() }
    }

    private static func url(_ name: String) -> URL? {
        let url = Bundle.main.url(forResource: name, withExtension: "wav")
        assert(url != nil, "Missing sound \(name).wav")
        return url
    }

    /// All files have one format, so one voice can play any of them.
    private static func read(_ name: String) -> AVAudioPCMBuffer? {
        guard let url = url(name), let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil else { return nil }
        return buffer
    }
}
