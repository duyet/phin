import Foundation
import Observation
import PhinCore

/// Ties the rules, the stage, sound, haptics and saved progress together for the views.
@MainActor
@Observable
final class GameModel {
    enum Mode: String {
        case cafe
        case relaxed
    }

    struct Result: Equatable {
        /// `nil` when the cup was not scored.
        var stars: Int?
        var comment: String
        var unlocked: Drink?
        /// This cup earned the last star on the menu.
        var completes: Bool
        /// The first gold seal for this drink.
        var sealed: Bool
        /// This cup was the cup of the day.
        var stamped: Bool
    }

    private enum Key {
        static let progress = "progress"
        static let mode = "mode"
        static let language = "language"
        static let sound = "sound"
        static let haptics = "haptics"
        static let music = "music"
    }

    // Saved
    private(set) var progress: PlayerProgress
    /// Whole days on the player's own calendar. Stored, so that the menu changes with it.
    private(set) var today = 0
    var mode: Mode {
        didSet { defaults.set(mode.rawValue, forKey: Key.mode) }
    }
    /// The phone's language until the player picks one.
    var language: Language {
        didSet { defaults.set(language.rawValue, forKey: Key.language) }
    }
    var say: Words { Words(language) }
    var soundOn: Bool {
        didSet {
            sounds.isOn = soundOn
            defaults.set(soundOn, forKey: Key.sound)
        }
    }
    var musicOn: Bool {
        didSet {
            sounds.musicOn = musicOn
            defaults.set(musicOn, forKey: Key.music)
        }
    }
    var hapticsOn: Bool {
        didSet {
            haptics.isOn = hapticsOn
            defaults.set(hapticsOn, forKey: Key.haptics)
        }
    }

    // The cup being made, or `nil` on the menu
    private(set) var stage: Stage?
    private(set) var step: BrewStep = .scoop
    private(set) var hint = ""
    /// Counts the frames. Only the sheet of ink reads it, so only that is drawn on every frame.
    private(set) var tick = 0
    /// What the sheet under the ink looks like. It stays the same for most of a cup.
    private(set) var ground: Ground?
    private(set) var canAdd = false
    private(set) var added: Set<Ingredient> = []
    private(set) var result: Result?
    private(set) var showsResult = false
    var isClean = false
    /// Who the cup is for, when a regular ordered it.
    private(set) var regular: Regular?

    var reduceMotion = false {
        didSet { stage?.calm = reduceMotion }
    }

    #if DEBUG
    /// Plays by itself, so that the screenshot test can catch things in motion.
    @ObservationIgnored private let autoplay = CommandLine.arguments.contains("-autoplay")
    /// Changes between the new and the old way to draw, a moment each, so that one run times both.
    @ObservationIgnored private let comparesDrawing = CommandLine.arguments.contains("-compareDrawing")
    private(set) var drawsAsBefore = false
    @ObservationIgnored private var cupsCompared = 0
    #endif

    /// When a jar that is not in the order last went in, on the clock of the stage.
    @ObservationIgnored private var strayAt: CGFloat = -9
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let clock = FrameClock()
    @ObservationIgnored private let sounds = SoundPlayer()
    @ObservationIgnored private let haptics = Haptics()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        #if DEBUG
        // Used by the UI test, so that every run starts from the same place.
        if CommandLine.arguments.contains("-freshStart") {
            for key in [Key.progress, Key.mode, Key.language, Key.sound, Key.music, Key.haptics] { defaults.removeObject(forKey: key) }
        }
        #endif
        progress = PlayerProgress(saved: defaults.data(forKey: Key.progress))
        mode = Mode(rawValue: defaults.string(forKey: Key.mode) ?? "") ?? .cafe
        language = Language(rawValue: defaults.string(forKey: Key.language) ?? "") ?? .preferred(from: Locale.preferredLanguages)
        soundOn = defaults.object(forKey: Key.sound) as? Bool ?? true
        musicOn = defaults.object(forKey: Key.music) as? Bool ?? true
        hapticsOn = defaults.object(forKey: Key.haptics) as? Bool ?? true
        sounds.isOn = soundOn
        sounds.musicOn = musicOn
        haptics.isOn = hapticsOn
        sounds.onInterruptionEnd = { [weak self] in
            // The haptic engine stops with the sound. It is only needed while a cup is made.
            if self?.stage != nil { self?.haptics.start() }
        }
        clock.onFrame = { [weak self] dt in self?.advance(dt) }
        clock.onPicture = { [weak self] in self?.refreshPicture() }
        refreshDay()
        #if DEBUG
        Meter.shared.keepsCups = comparesDrawing
        if CommandLine.arguments.contains("-unlockAll") {
            for (index, drink) in DrinkMenu.drinks.enumerated() { progress.record(drink, stars: index % 4 == 3 ? 2 : 3) }
        }
        #endif
    }

    // MARK: Settings

    func resetProgress() {
        progress = PlayerProgress()
        defaults.removeObject(forKey: Key.progress)
    }

    // MARK: Cups

    private func refreshDay() {
        let calendar = Calendar.current
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let day = calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: .now)).day ?? 0
        if day != today { today = day }
    }

    var drink: Drink? { stage?.session.drink }
    var isOwnDrink: Bool { stage != nil && drink == nil }
    var isScored: Bool { mode == .cafe && drink != nil }

    var tray: [Ingredient] {
        DrinkMenu.tray(for: drink, withExtras: isScored)
    }

    /// Starts a cup. Pass `nil` to make a drink of your own.
    func start(_ drink: Drink?, for regular: Regular? = nil) {
        if let drink, !progress.isUnlocked(drink) { return }
        #if DEBUG
        let tapped = Meter.now
        #endif
        let stage = Stage(session: BrewSession(drink: drink))
        stage.calm = reduceMotion
        self.stage = stage
        ground = groundNow(stage)
        self.regular = regular
        step = .scoop
        added = []
        canAdd = false
        result = nil
        showsResult = false
        strayAt = -9
        hint = currentHint(stage)
        #if DEBUG
        let before = Meter.now
        sounds.start()
        let sound = Meter.ms(since: before)
        haptics.start()
        Meter.shared.opened(at: tapped, sound: sound, haptics: Meter.ms(since: before) - sound)
        #else
        sounds.start()
        haptics.start()
        #endif
        clock.start()
    }

    func again() { start(drink, for: regular) }

    /// Every third cup is for a regular, if one is waiting.
    func nextOrder() {
        if progress.cups % 3 == 0, let visit = progress.visitor {
            start(visit.drink, for: visit.regular)
        } else {
            start(progress.nextDrink)
        }
    }

    func leave() {
        clock.stop()
        #if DEBUG
        Meter.shared.closed()
        #endif
        sounds.stop()
        haptics.stop()
        stage = nil
        result = nil
        showsResult = false
        isClean = false
        refreshDay()
    }

    func add(_ ingredient: Ingredient) {
        guard let stage, stage.add(ingredient) else { return }
        added.insert(ingredient)
        if !stage.session.belongs(ingredient) { strayAt = stage.clock }
        sounds.tap()
        haptics.tap(0.5)
    }

    /// For your own drink: you decide when it is done.
    func finishOwnDrink(stir: Bool) {
        guard let stage, !stage.busyPouring else { return }
        stage.finishAdding(stir: stir)
    }

    // MARK: Time

    func pause() {
        clock.stop()
        stage?.release()
        sounds.stop(ringingOut: false)
        sounds.stopMusic()
        haptics.stop()
    }

    func resume() {
        refreshDay()
        sounds.startMusic()
        guard stage != nil else { return }
        sounds.start()
        haptics.start()
        clock.start()
    }

    private func advance(_ dt: CGFloat) {
        guard let stage else { return }
        #if DEBUG
        let start = Meter.now
        var soundTime = 0.0, hapticsTime = 0.0
        defer {
            Meter.shared.stepped(
                Meter.ms(since: start), sound: soundTime, haptics: hapticsTime,
                scene: "\(stage.scene)", way: drawsAsBefore ? "before" : "now"
            )
        }
        if autoplay { playAlone(stage) }
        #endif
        stage.step(dt)

        let cues = stage.cues
        stage.cues.removeAll()
        #if DEBUG
        let soundStart = Meter.now
        #endif
        for cue in cues { sounds.play(cue, fullness: stage.session.dripped, combo: stage.combo) }
        sounds.setLoops(
            water: stage.flow * stage.wet,
            coffee: stage.scoopFlow,
            cream: stage.pourFlow,
            stirring: min(1, stage.stirSpeed / 6)
        )
        #if DEBUG
        soundTime = Meter.ms(since: soundStart)
        let hapticsStart = Meter.now
        #endif
        for cue in cues { haptics.play(cue) }
        haptics.setPouring(max(stage.flow * stage.wet, stage.scoopFlow * 0.7))
        #if DEBUG
        hapticsTime = Meter.ms(since: hapticsStart)
        #endif

        // Only touch observed values when they change, so views are not rebuilt every frame.
        if step != stage.session.step {
            step = stage.session.step
            if step == .served { finish(stage) }
        }
        if canAdd != stage.readyToAdd { canAdd = stage.readyToAdd }
        let text = currentHint(stage)
        if hint != text { hint = text }
        if step == .served, !showsResult, stage.stepTime > 1.4 {
            showsResult = true
            sounds.playResult(stars: result?.stars ?? 0, unlocked: result?.unlocked != nil || result?.completes == true || result?.sealed == true)
        }
    }

    private func refreshPicture() {
        guard let stage else { return }
        tick &+= 1
        let now = groundNow(stage)
        if ground != now { ground = now }
        #if DEBUG
        if comparesDrawing { compareDrawing(stage) }
        #endif
    }

    #if DEBUG
    /// Makes four cups and tells the test when it is done. The two ways take turns of a second
    /// and a half, and change places in every other cup, so both meet every part of a cup.
    private func compareDrawing(_ stage: Stage) {
        let before = (Int(stage.clock / 1.5) + cupsCompared) % 2 == 1
        if drawsAsBefore != before { drawsAsBefore = before }
        guard step == .served, stage.stepTime > 3 else { return }
        cupsCompared += 1
        if cupsCompared < 4 { return again() }
        leave()
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName("net.duyet.phin.compared" as CFString), nil, nil, true
        )
    }

    private func playAlone(_ stage: Stage) {
        switch stage.session.step {
        case .scoop, .bloom, .fill, .stir:
            if !stage.helping, stage.stepTime > 0.8 { stage.help() }
        case .add:
            if stage.readyToAdd, !stage.busyPouring, let next = stage.session.missing.first { add(next) }
        case .drip, .served:
            break
        }
    }
    #endif

    private func finish(_ stage: Stage) {
        let session = stage.session
        let score = isScored ? Score(session) : nil
        let wasComplete = progress.isComplete
        let hadSeal = session.drink.map { progress.hasSeal($0) } ?? false
        let hadThree = session.drink.map { progress.bestStars(for: $0) == 3 } ?? false
        refreshDay()
        let stamped = session.drink.map { progress.stamp(today, for: $0) } ?? false
        let sealed = score?.isSealed ?? false
        let unlocked = progress.record(session.drink, stars: score?.stars, sealed: sealed)
        var words = comment(session, score)
        if let regular, score.map({ $0.stars >= 2 }) ?? true, progress.visitor?.regular == regular {
            words = say(progress.welcome(regular))
        } else if let score, score.weakest == nil, hadThree, !hadSeal, !sealed {
            words = say("Catch %1 drops in a row in a perfect cup for a gold seal.", "\(BrewSession.aromaGoal)")
        }
        if let data = progress.encoded() { defaults.set(data, forKey: Key.progress) }
        result = Result(
            stars: score?.stars,
            comment: words,
            unlocked: unlocked,
            completes: progress.isComplete && !wasComplete,
            sealed: sealed && !hadSeal,
            stamped: stamped
        )
    }

    // MARK: Words

    private func currentHint(_ stage: Stage) -> String {
        let session = stage.session
        switch session.step {
        case .scoop:
            if stage.needsMore { return say("A little more coffee") }
            if stage.heaped { return stage.pressing ? say("Stop there") : say("That is enough") }
            return say("Hold to add coffee")
        case .bloom:
            if session.water >= BrewSession.bloomMinimum {
                return stage.pressing ? say("Let go to let it bloom") : say("Let it bloom")
            }
            return say("Hold to wet the coffee")
        case .fill:
            if session.water >= 0.93 { return stage.pressing ? say("Stop there") : say("Tap the lid") }
            return say("Pour up to the line")
        case .drip:
            if session.fullAroma, stage.combo > 0 { return say("Full aroma. %1 in a row", "\(stage.combo)") }
            if stage.combo > 1 { return say("%1 in a row", "\(stage.combo)") }
            return session.dripped > 0.2 ? say("Tap as each drop lands, or hold to hurry") : say("Now, wait")
        case .add:
            if session.drink == nil { return say("Add anything you like") }
            if stage.clock - strayAt < 2 { return say("Not in this order, but go on") }
            let missing = session.missing.map { say($0.name).lowercased() }
            return missing.isEmpty ? say("Lovely") : say("Add %1", missing.formatted(.list(type: .and).locale(say.locale)))
        case .stir:
            return say("Stir in circles")
        case .served:
            return ""
        }
    }

    private func comment(_ session: BrewSession, _ score: Score?) -> String {
        guard let drink = session.drink else { return say("A drink of your own. Enjoy it.") }
        guard let score else { return say(drink.note) }
        switch score.weakest {
        case .grounds:
            return session.grounds > session.groundsGoal ? say("Try a little less coffee next time.") : say("Try a little more coffee next time.")
        case .bloom:
            return say("Wet the coffee first, then pause before you fill the phin.")
        case .water:
            return session.water > 1 ? say("Stop pouring at the copper line.") : say("Pour right up to the copper line.")
        case .recipe:
            return say("Tasty, but not quite the recipe.")
        case nil:
            return say(drink.note)
        }
    }
}
