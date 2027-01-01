import AVFoundation

/// Plays the small sound files made by tools/make_sounds.py.
@MainActor
final class SoundPlayer {
    var isOn = true {
        didSet { if !isOn { halt() } else if isWanted { start() } }
    }
    var musicOn = true {
        didSet { if !musicOn { music?.pause() } else if musicWanted { startMusic() } }
    }

    /// Called when a call or an alarm is over, for whatever else it stopped.
    var onInterruptionEnd: (() -> Void)?

    private var isWanted = false
    private var isRunning = false
    private var musicWanted = false
    private var shots: [String: [AVAudioPlayer]] = [:]
    private var turn: [String: Int] = [:]
    private var loops: [String: AVAudioPlayer] = [:]
    private var music: AVAudioPlayer?

    private nonisolated static let shotNames = [
        "drop1", "drop2", "drop3", "drop4", "drop5", "drop6",
        "bubble1", "bubble2", "bubble3", "metal", "metal-soft", "reached", "ice", "plop", "grain", "served",
        "note1", "note2", "note3", "note4", "note5", "note6",
        "star1", "star2", "star3", "unlock", "tap",
    ]
    private nonisolated static let loopNames = ["street", "water", "coffee", "cream", "stir"]

    /// The players, made away from the main thread and then handed over.
    private struct Kit: @unchecked Sendable {
        var shots: [String: [AVAudioPlayer]] = [:]
        var loops: [String: AVAudioPlayer] = [:]
        var music: AVAudioPlayer?
    }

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
    }

    /// The system stopped the players. Start again what was wanted.
    private func recover() {
        try? AVAudioSession.sharedInstance().setActive(true)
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
            music?.pause()
        } else if musicWanted {
            startMusic()
        }
    }

    /// Opening the files takes long enough to drop frames, so it happens once, in the
    /// background, while the menu is on the screen.
    func load() async {
        let kit = await Task.detached(priority: .userInitiated) { Self.makeKit() }.value
        shots = kit.shots
        loops = kit.loops
        music = kit.music
        if isWanted { start() }
        if musicWanted { startMusic() }
    }

    func start() {
        isWanted = true
        guard isOn, !isRunning, !loops.isEmpty else { return }
        loops["street"]?.volume = 0.35
        loops["street"]?.play()
        isRunning = true
    }

    func stop() {
        isWanted = false
        halt()
    }

    private func halt() {
        for player in loops.values { player.pause() }
        isRunning = false
    }

    func startMusic() {
        musicWanted = true
        // The player's own music comes first.
        guard musicOn, let music, !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else { return }
        music.volume = 0.4
        music.play()
    }

    func stopMusic() {
        musicWanted = false
        music?.pause()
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
        set("water", water * 0.75)
        set("coffee", coffee * 0.5)
        set("cream", cream * 0.45)
        set("stir", stirring * 0.5)
        // A phone call or alarm can stop the street; pick it up again.
        if let street = loops["street"], !street.isPlaying { street.play() }
    }

    private func set(_ name: String, _ volume: CGFloat) {
        guard let player = loops[name] else { return }
        let goal = Float(volume)
        // Glide, so that starting and stopping never clicks.
        let glide = player.volume + (goal - player.volume) * 0.3
        let next = glide < 0.002 ? 0 : glide
        if player.volume != next { player.volume = next }
        // A loop that cannot be heard rests.
        if next > 0, !player.isPlaying { player.play() }
        if next == 0, player.isPlaying { player.pause() }
    }

    private func play(_ name: String, volume: Float, after delay: TimeInterval = 0) {
        guard isRunning, let players = shots[name], !players.isEmpty else { return }
        let index = (turn[name] ?? 0) % players.count
        turn[name] = index + 1
        let player = players[index]
        player.volume = volume
        player.currentTime = 0
        if delay > 0 {
            player.play(atTime: player.deviceCurrentTime + delay)
        } else {
            player.play()
        }
    }

    private nonisolated static func makeKit() -> Kit {
        // Ambient: obeys the silent switch and mixes with the player's own music.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient)
        try? session.setActive(true)
        var kit = Kit()
        for name in shotNames {
            // Two of each, so a sound can overlap itself.
            kit.shots[name] = (0..<2).compactMap { _ in player(name) }
        }
        for name in loopNames {
            let loop = player(name)
            loop?.numberOfLoops = -1
            loop?.volume = 0
            kit.loops[name] = loop
        }
        kit.music = player("music")
        kit.music?.numberOfLoops = -1
        return kit
    }

    private nonisolated static func player(_ name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else {
            assertionFailure("Missing sound \(name).wav")
            return nil
        }
        let player = try? AVAudioPlayer(contentsOf: url)
        player?.prepareToPlay()
        return player
    }
}
