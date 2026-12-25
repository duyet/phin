import PhinCore
import SwiftUI

/// Paints the pictures that do not change from frame to frame, once per screen size.
@MainActor
@Observable
final class ArtStore {
    private(set) var images: [String: Image] = [:]
    private(set) var frame: StageFrame?
    private(set) var portraits: [String: Image] = [:]
    @ObservationIgnored private var paintedFor: CGSize = .zero

    static let portraitSize = CGSize(width: 176, height: 250)

    func prepare(size: CGSize, safeBottom: CGFloat, scale: CGFloat) {
        guard size.width > 1, size.height > 1, size != paintedFor else { return }
        paintedFor = size
        let f = StageFrame(width: size.width, height: size.height, safeBottom: safeBottom)
        let full = scale * f.unit
        let prop = full * f.k * 1.2

        var painted: [String: Image] = [:]
        painted["street"] = paint(f.vw, f.vh, scale: 1, blur: 9) { drawStreet($0, f.vw, f.vh, f.edge, f.k) }
        painted["table"] = paint(f.vw, f.vh, scale: full) { p in
            drawPlanks(p, f.vw, f.vh, f.edge)
            p.save()
            p.translate(f.cx, f.base)
            p.scale(f.k, f.k)
            drawTableProps(p)
            p.restore()
        }
        painted["light"] = paint(f.vw, f.vh, scale: 1) { drawLight($0, f.vw, f.vh) }
        painted["kettle"] = paint(204, 168, scale: prop) { p in
            p.translate(14, 92)
            drawKettle(p)
        }
        painted["phin"] = paint(208, 184, scale: prop) { p in
            p.translate(104, 138)
            drawPhinBody(p)
        }
        painted["lid"] = paint(168, 82, scale: prop) { p in
            p.translate(84, 40)
            drawPhinLid(p)
        }
        painted["grounds"] = paint(144, 64, scale: prop) { p in
            p.translate(72, 32)
            drawGrounds(p)
        }
        images = painted
        frame = f

        if portraits.isEmpty {
            for drink in DrinkMenu.drinks {
                portraits[drink.id] = paint(Self.portraitSize.width, Self.portraitSize.height, scale: 2) { p in
                    p.translate(Self.portraitSize.width / 2, Self.portraitSize.height - 18)
                    drawFinishedDrink(p, drink)
                }
            }
        }
    }

    private func paint(
        _ width: CGFloat, _ height: CGFloat, scale: CGFloat, blur: CGFloat = 0, draw: @escaping (Pen) -> Void
    ) -> Image? {
        let canvas = Canvas { context, _ in draw(Pen(context)) }
            .frame(width: width, height: height)
            .blur(radius: blur, opaque: blur > 0)
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = scale
        guard let picture = renderer.cgImage else { return nil }
        return Image(decorative: picture, scale: scale)
    }
}
