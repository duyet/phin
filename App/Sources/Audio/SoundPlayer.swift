import AVFoundation

/// Plays the small sound files made by tools/make_sounds.py.
@MainActor
final class SoundPlayer {
    var isOn = true {
        didSet { if !isOn { halt() } else if isWanted { start() } }
    }

    private var isWanted = false
    private var isRunning = false
    private var shots: [String: [AVAudioPlayer]] = [:]
    private var turn: [String: Int] = [:]
    private var loops: [String: AVAudioPlayer] = [:]

    private static let shotNames = [
        "drop1", "drop2", "drop3", "drop4", "drop5", "drop6",
        "bubble1", "bubble2", "bubble3", "metal", "metal-soft", "reached", "ice", "plop", "grain", "served",
    ]
    private static let loopNames = ["street", "water", "coffee", "cream", "stir"]

    func start() {
        isWanted = true
        guard isOn, !isRunning else { return }
        load()
        // Ambient: obeys the silent switch and mixes with the player's own music.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient)
        try? session.setActive(true)
        for (name, player) in loops {
            player.volume = name == "street" ? 0.35 : 0
            player.play()
        }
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

    func play(_ cue: Cue, fullness: Double) {
        switch cue {
        case .drop:
            // Drops ring a little higher as the glass fills.
            let low = Int(fullness * 3)
            play("drop\(min(6, low + Int.random(in: 1...3)))", volume: Float.random(in: 0.45...0.7))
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

    func setLoops(water: CGFloat, coffee: CGFloat, cream: CGFloat, stirring: CGFloat) {
        guard isRunning else { return }
        set("water", water * 0.75)
        set("coffee", coffee * 0.5)
        set("cream", cream * 0.45)
        set("stir", stirring * 0.5)
    }

    private func set(_ name: String, _ volume: CGFloat) {
        guard let player = loops[name] else { return }
        let goal = Float(volume)
        // Glide, so that starting and stopping never clicks.
        let next = player.volume + (goal - player.volume) * 0.3
        player.volume = next < 0.002 ? 0 : next
        // A phone call or alarm can stop a loop; pick it up again.
        if goal > 0.05, !player.isPlaying { player.play() }
    }

    private func play(_ name: String, volume: Float) {
        guard isRunning, let players = shots[name], !players.isEmpty else { return }
        let index = (turn[name] ?? 0) % players.count
        turn[name] = index + 1
        let player = players[index]
        player.volume = volume
        player.currentTime = 0
        player.play()
    }

    private func load() {
        guard loops.isEmpty else { return }
        for name in Self.shotNames {
            // Two of each, so a sound can overlap itself.
            shots[name] = (0..<2).compactMap { _ in player(name) }
        }
        for name in Self.loopNames {
            let loop = player(name)
            loop?.numberOfLoops = -1
            loops[name] = loop
        }
    }

    private func player(_ name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else {
            assertionFailure("Missing sound \(name).wav")
            return nil
        }
        let player = try? AVAudioPlayer(contentsOf: url)
        player?.prepareToPlay()
        return player
    }
}
