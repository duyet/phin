import CoreHaptics

/// Small taps for drops, metal and ice, and a soft hum while pouring.
/// Does nothing on devices without a haptic engine, such as iPad.
@MainActor
final class Haptics {
    var isOn = true {
        didSet { if !isOn { setPouring(0) } }
    }

    private var engine: CHHapticEngine?
    private var hum: CHHapticPatternPlayer?
    private var isHumming = false

    func start() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            if engine == nil {
                let engine = try CHHapticEngine()
                engine.playsHapticsOnly = true
                engine.isAutoShutdownEnabled = false
                self.engine = engine
            }
            try engine?.start()
        } catch {
            engine = nil
        }
        // Players do not survive an engine restart.
        hum = nil
        isHumming = false
    }

    func stop() {
        setPouring(0)
        engine?.stop(completionHandler: nil)
    }

    func play(_ cue: Cue) {
        switch cue {
        case .drop: tap(0.35, sharpness: 0.3)
        case .caught: tap(0.75, sharpness: 0.7)
        case .metal: tap(0.9, sharpness: 0.8)
        case .metalSoft: tap(0.45, sharpness: 0.6)
        case .reached: tap(0.7, sharpness: 0.5)
        case .ice: tap(0.6, sharpness: 0.9)
        case .plop: tap(0.4, sharpness: 0.2)
        case .served: tap(0.8, sharpness: 0.4)
        case .bubble, .grain: break
        }
    }

    func tap(_ strength: Float, sharpness: Float = 0.5) {
        guard isOn, let engine else { return }
        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: strength),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: 0
        )
        guard let pattern = try? CHHapticPattern(events: [event], parameters: []) else { return }
        try? engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
    }

    func setPouring(_ amount: CGFloat) {
        let shouldHum = isOn && amount > 0.3
        guard shouldHum != isHumming, let engine else { return }
        isHumming = shouldHum
        if shouldHum {
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.22),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1),
                ],
                relativeTime: 0,
                duration: 30
            )
            guard let pattern = try? CHHapticPattern(events: [event], parameters: []) else { return }
            hum = try? engine.makePlayer(with: pattern)
            try? hum?.start(atTime: CHHapticTimeImmediate)
        } else {
            try? hum?.stop(atTime: CHHapticTimeImmediate)
            hum = nil
        }
    }
}
