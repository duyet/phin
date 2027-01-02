import OSLog
import PhinCore
import SwiftUI

/// Engraves the pictures that do not change, once per screen size, away from the main thread.
@MainActor
@Observable
final class ArtStore {
    /// Pictures for the stage, by name.
    private(set) var prints: [String: Print] = [:]
    private(set) var frame: StageFrame?
    /// A cup can be made once the stage is engraved.
    var isReady: Bool { !prints.isEmpty }
    /// Finished drinks for the menu, and a large one for the next order.
    private(set) var portraits: [String: Image] = [:]
    private(set) var heroes: [String: Image] = [:]
    /// Words and controls grow a little on larger screens.
    private(set) var typeScale: CGFloat = 1
    private(set) var safeTop: CGFloat = 0
    private(set) var safeBottom: CGFloat = 0

    @ObservationIgnored private var heroPrints: [String: Print] = [:]
    @ObservationIgnored private var menuDensity: CGFloat = 0
    @ObservationIgnored private var paintedFor: CGSize = .zero

    /// Size of a glass in the menu, and the part of the drawing that is shown.
    static let menuSize: CGFloat = 0.63
    static let glassBox = CGRect(x: -80, y: -236, width: 160, height: 262)
    static let heroBox = CGRect(x: -80, y: -236, width: 200, height: 266)
    /// Height of the row of jars before it is scaled.
    static let trayHeight: CGFloat = 116

    func prepare(size: CGSize, safeTop: CGFloat, safeBottom: CGFloat, scale: CGFloat, next: Drink) async {
        guard size.width > 1, size.height > 1, size != paintedFor else { return }
        let unit = min(size.width / 390, size.height / 640)
        let type = clamp(min(unit, size.height / 844), 1, 1.35)
        let new = StageFrame(
            width: size.width, height: size.height, safeBottom: safeBottom, trayPoints: Self.trayHeight * type
        )

        // Nothing is finished for this size yet, so coming back to the last one engraves again.
        paintedFor = .zero

        #if DEBUG
        let start = Date.now
        defer {
            let words = String(format: "engraved for %.0f x %.0f in %.2f s", size.width, size.height, Date.now.timeIntervalSince(start))
            Logger(subsystem: "net.duyet.phin", category: "frames").notice("\(words, privacy: .public)")
        }
        #endif

        // Words and controls can stand at once. The glasses follow when they are engraved.
        self.safeTop = safeTop
        self.safeBottom = safeBottom
        typeScale = type
        frame = new
        #if DEBUG
        Meter.shared.reached("the words of the menu can be laid out")
        #endif

        // A window that is being resized asks for many sizes in a row. Wait until it rests.
        if isReady {
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
        }

        // The menu goes first, because that is what the player sees first. The stage waits only
        // for a free core, never for the main thread, which has the first layout to do.
        let density = scale * type
        let stageDensity = scale * new.unit * new.q
        let menuSize = Self.menuSize
        var menuPrints: [String: Print] = [:]
        async let engraved = Self.engrave(stageEtchings(), density: stageDensity, priority: .medium)
        if density != menuDensity {
            async let small = Self.engrave(glassEtchings(menuSize), density: density)
            async let large = Self.engrave(glassEtchings(1), density: density)
            let (smallPrints, bigPrints) = await (small, large)
            guard !Task.isCancelled else { return }
            menuDensity = density
            menuPrints = smallPrints
            heroPrints = bigPrints
            heroes = [:]
        }

        if !menuPrints.isEmpty {
            #if DEBUG
            let started = Meter.now
            var first: Double?
            #endif
            var painted: [String: Image] = [:]
            for drink in DrinkMenu.drinks {
                painted[drink.id] = paint(Self.glassBox, scale: density, size: Self.menuSize, prints: menuPrints) { pen in
                    drawFinishedDrink(pen, drink, Self.menuSize)
                }
                #if DEBUG
                first = first ?? Meter.ms(since: started)
                #endif
            }
            portraits = painted
            #if DEBUG
            Meter.note(String(format: "painted %d drinks in %.1f ms, the first in %.1f ms", painted.count, Meter.ms(since: started), first ?? 0))
            Meter.shared.reached("the menu has its glasses")
            #endif
        }
        paintedFor = size
        makeHero(for: next)

        let stage = await engraved
        guard !Task.isCancelled, paintedFor == size else { return }
        prints = stage
        #if DEBUG
        Meter.shared.launchEnded()
        #endif
    }

    /// The large glass beside the next order.
    func makeHero(for drink: Drink) {
        guard heroes[drink.id] == nil, !heroPrints.isEmpty else { return }
        heroes[drink.id] = paint(Self.heroBox, scale: menuDensity, size: 1, prints: heroPrints) { pen in
            pen.stamp("shade")
            drawFinishedDrink(pen, drink, 1)
        }
    }

    private func paint(
        _ box: CGRect, scale: CGFloat, size: CGFloat, prints: [String: Print], draw: @escaping (Pen) -> Void
    ) -> Image? {
        let canvas = Canvas { context, _ in
            let pen = Pen(context, prints: prints)
            pen.scale(size, size)
            pen.translate(-box.minX, -box.minY)
            pen.layer(draw)
        }
        .frame(width: box.width * size, height: box.height * size)
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = scale
        guard let picture = renderer.cgImage else { return nil }
        return Image(decorative: picture, scale: scale)
    }

    private struct Plate: @unchecked Sendable {
        let name: String
        let picture: CGImage
        let box: CGRect
        #if DEBUG
        let inkTime: Double
        let fillTime: Double
        #endif
    }

    /// `density` is the number of pixels for each unit of the page.
    private nonisolated static func engrave(
        _ list: [Etching], density: CGFloat, priority: TaskPriority = .userInitiated
    ) async -> [String: Print] {
        #if DEBUG
        let start = Meter.now
        #endif
        return await withTaskGroup(of: Plate?.self) { group in
            for (index, etching) in list.enumerated() {
                group.addTask(priority: priority) {
                    // Not worth finishing for a size that is already gone.
                    Task.isCancelled ? nil : plate(etching, seed: 101 + index * 7, density: density)
                }
            }
            var prints: [String: Print] = [:]
            #if DEBUG
            var plates: [Plate] = []
            defer { noteTimes(plates, wall: Meter.ms(since: start)) }
            #endif
            for await plate in group {
                guard let plate else { continue }
                #if DEBUG
                plates.append(plate)
                #endif
                prints[plate.name] = Print(image: Image(decorative: plate.picture, scale: 1), box: plate.box)
            }
            return prints
        }
    }

    #if DEBUG
    private nonisolated static func noteTimes(_ plates: [Plate], wall: Double) {
        let pixels = plates.reduce(0) { $0 + $1.picture.width * $1.picture.height }
        let slow = plates.sorted { $0.inkTime + $0.fillTime > $1.inkTime + $1.fillTime }.prefix(6)
        let names = slow.map { String(format: "%@ %.1f+%.1f", $0.name, $0.inkTime, $0.fillTime) }.joined(separator: ", ")
        Meter.note(String(
            format: "engraving %d pictures, %.1f million pixels, took %.1f ms on %d cores; lines %.1f and filling %.1f ms in all; slowest %@",
            plates.count, Double(pixels) / 1e6, wall, ProcessInfo.processInfo.activeProcessorCount,
            plates.reduce(0) { $0 + $1.inkTime }, plates.reduce(0) { $0 + $1.fillTime }, names
        ))
    }
    #endif

    private nonisolated static func plate(_ etching: Etching, seed: Int, density: CGFloat) -> Plate? {
        #if DEBUG
        let start = Meter.now
        #endif
        let ink = Ink(seed, etching.s)
        etch(ink, etching.name)
        #if DEBUG
        let inkTime = Meter.ms(since: start)
        #endif

        let pixels = etching.s * density
        let width = Int((etching.w * pixels).rounded(.up))
        let height = Int((etching.h * pixels).rounded(.up))
        guard width > 0, height > 0, let space = CGColorSpace(name: CGColorSpace.sRGB), let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: density, y: -density)
        context.translateBy(x: -etching.x * etching.s, y: -etching.y * etching.s)
        if etching.pale {
            context.setFillColor(red: 244 / 255, green: 236 / 255, blue: 219 / 255, alpha: 1)
        } else {
            context.setFillColor(red: 35 / 255, green: 23 / 255, blue: 18 / 255, alpha: 1)
        }
        for shape in ink.shapes {
            context.addLines(between: shape.map { CGPoint(x: $0.x, y: $0.y) })
            context.fillPath()
        }
        for blot in ink.blots {
            context.fillEllipse(in: CGRect(x: blot.x - blot.r, y: blot.y - blot.r, width: blot.r * 2, height: blot.r * 2))
        }
        guard let picture = context.makeImage() else { return nil }
        let box = CGRect(x: etching.x, y: etching.y, width: CGFloat(width) / pixels, height: CGFloat(height) / pixels)
        #if DEBUG
        return Plate(name: etching.name, picture: picture, box: box, inkTime: inkTime, fillTime: Meter.ms(since: start) - inkTime)
        #else
        return Plate(name: etching.name, picture: picture, box: box)
        #endif
    }
}
