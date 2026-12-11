import SwiftUI
import UIKit

// Pegatinas (stickers placed on the photo) and Dibujar (finger drawing).
// Positions are stored from 0 to 1 inside the picture area, so the same
// decorations line up on the screen, in thumbnails and in prints.

enum StickerKind: String, Codable, CaseIterable, Identifiable {
    case estrella, corazon, corona, flor, arcoiris, sol, gato, nube

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .estrella: return "star.fill"
        case .corazon: return "heart.fill"
        case .corona: return "crown.fill"
        case .flor: return "camera.macro"
        case .arcoiris: return "rainbow"
        case .sol: return "sun.max.fill"
        case .gato: return "cat.fill"
        case .nube: return "cloud.fill"
        }
    }

    var color: UIColor {
        switch self {
        case .estrella, .corona, .sol: return UIColor(Theme.yellow)
        case .corazon: return UIColor(Theme.coral)
        case .flor: return UIColor(Theme.rose)
        case .arcoiris: return UIColor(Theme.purple)
        case .gato: return UIColor(Theme.ink)
        case .nube: return UIColor(Theme.blue)
        }
    }

    var multicolor: Bool { self == .arcoiris }

    func name(_ lang: AppLanguage) -> String {
        let names: (es: String, en: String)
        switch self {
        case .estrella: names = ("Estrella", "Star")
        case .corazon: names = ("Corazón", "Heart")
        case .corona: names = ("Corona", "Crown")
        case .flor: names = ("Flor", "Flower")
        case .arcoiris: names = ("Arcoíris", "Rainbow")
        case .sol: names = ("Sol", "Sun")
        case .gato: names = ("Gato", "Cat")
        case .nube: names = ("Nube", "Cloud")
        }
        return lang == .es ? names.es : names.en
    }

    /// SwiftUI view of the sticker.
    var view: some View {
        Image(systemName: symbol)
            .resizable()
            .scaledToFit()
            .symbolRenderingMode(multicolor ? .multicolor : .monochrome)
            .foregroundStyle(Color(uiColor: color))
            .shadow(color: .white, radius: 0, x: 2, y: 2)
            .shadow(color: .white, radius: 0, x: -2, y: -2)
    }

    /// Picture of the sticker for printing.
    func uiImage(pointSize: CGFloat) -> UIImage? {
        var config = UIImage.SymbolConfiguration(pointSize: pointSize, weight: .bold)
        if multicolor {
            config = config.applying(UIImage.SymbolConfiguration.preferringMulticolor())
            return UIImage(systemName: symbol, withConfiguration: config)
        }
        return UIImage(systemName: symbol, withConfiguration: config)?
            .withTintColor(color, renderingMode: .alwaysOriginal)
    }
}

struct PlacedSticker: Codable, Hashable, Identifiable {
    var id = UUID()
    var kind: StickerKind
    /// Center, 0...1 inside the picture area.
    var x: Double = 0.5
    var y: Double = 0.5
    /// Width of the sticker as a fraction of the picture width.
    var size: Double = 0.24
    /// A "Sticker mágico" cut-out from "Mis stickers" (used instead of `kind`).
    var custom: UUID? = nil
    /// Turn, in degrees.
    var rotation: Double = 0
    /// A color emoji sticker from the menus (used instead of `kind`).
    var emoji: String? = nil

    /// How far a sticker can go and how big it can get.
    static let positionRange: ClosedRange<Double> = -0.15...1.15
    static let sizeRange: ClosedRange<Double> = 0.06...1.6

    init(kind: StickerKind) { self.kind = kind }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        kind = (try? c.decode(StickerKind.self, forKey: .kind)) ?? .estrella
        x = (try? c.decode(Double.self, forKey: .x)) ?? 0.5
        y = (try? c.decode(Double.self, forKey: .y)) ?? 0.5
        size = (try? c.decode(Double.self, forKey: .size)) ?? 0.24
        custom = try? c.decodeIfPresent(UUID.self, forKey: .custom)
        rotation = (try? c.decodeIfPresent(Double.self, forKey: .rotation)) ?? 0
        emoji = try? c.decodeIfPresent(String.self, forKey: .emoji)
    }

    @ViewBuilder var view: some View {
        if let custom, let img = StickerFiles.image(custom) {
            Image(uiImage: img)
                .resizable()
                .scaledToFit()
                .shadow(color: .black.opacity(0.2), radius: 2, y: 2)
        } else if let emoji {
            Image(uiImage: EmojiArt.image(emoji))
                .resizable()
                .scaledToFit()
                .shadow(color: .white, radius: 0, x: 2, y: 2)
                .shadow(color: .white, radius: 0, x: -2, y: -2)
        } else {
            kind.view
        }
    }

    func uiImage(pointSize: CGFloat) -> UIImage? {
        if let custom { return StickerFiles.image(custom) }
        if let emoji { return EmojiArt.image(emoji) }
        return kind.uiImage(pointSize: pointSize)
    }
}

/// The six inks of the design plus the rainbow brush.
enum Ink: Int, Codable, CaseIterable, Identifiable {
    case rojo, amarillo, verde, azul, morado, rosa, arcoiris

    var id: Int { rawValue }

    var color: Color {
        switch self {
        case .rojo: return Theme.coral
        case .amarillo: return Theme.yellow
        case .verde: return Theme.green
        case .azul: return Theme.blue
        case .morado: return Theme.purple
        case .rosa: return Theme.rose
        case .arcoiris: return Theme.coral
        }
    }

    func name(_ lang: AppLanguage) -> String {
        let names: (es: String, en: String)
        switch self {
        case .rojo: names = ("Rojo", "Red")
        case .amarillo: names = ("Amarillo", "Yellow")
        case .verde: names = ("Verde", "Green")
        case .azul: names = ("Azul", "Blue")
        case .morado: names = ("Morado", "Purple")
        case .rosa: names = ("Rosa", "Pink")
        case .arcoiris: names = ("Pincel arcoíris", "Rainbow brush")
        }
        return lang == .es ? names.es : names.en
    }

    /// Rainbow strokes change color along the line.
    static func rainbow(_ t: Double) -> Color {
        Color(hue: t.truncatingRemainder(dividingBy: 1), saturation: 0.75, brightness: 0.95)
    }
}

struct Stroke: Codable, Hashable {
    var ink: Ink
    var thick: Bool
    /// Points from 0 to 1 inside the picture area.
    var points: [CGPoint]

    /// Line width as a fraction of the picture width.
    var widthFraction: CGFloat { thick ? 0.035 : 0.012 }
}

enum DecorationDrawing {
    /// Draws strokes and stickers into a UIKit context, inside `area`.
    static func draw(strokes: [Stroke], stickers: [PlacedSticker], in area: CGRect, context: CGContext) {
        func map(_ p: CGPoint) -> CGPoint {
            CGPoint(x: area.minX + p.x * area.width, y: area.minY + p.y * area.height)
        }
        context.saveGState()
        context.setLineCap(.round)
        context.setLineJoin(.round)
        for stroke in strokes where !stroke.points.isEmpty {
            context.setLineWidth(stroke.widthFraction * area.width)
            if stroke.points.count == 1 {
                let p = map(stroke.points[0])
                let r = stroke.widthFraction * area.width / 2
                context.setFillColor(UIColor(stroke.ink == .arcoiris ? Ink.rainbow(0) : stroke.ink.color).cgColor)
                context.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
                continue
            }
            if stroke.ink == .arcoiris {
                for i in 1..<stroke.points.count {
                    context.setStrokeColor(UIColor(Ink.rainbow(Double(i) / 60)).cgColor)
                    context.move(to: map(stroke.points[i - 1]))
                    context.addLine(to: map(stroke.points[i]))
                    context.strokePath()
                }
            } else {
                context.setStrokeColor(UIColor(stroke.ink.color).cgColor)
                context.move(to: map(stroke.points[0]))
                for p in stroke.points.dropFirst() { context.addLine(to: map(p)) }
                context.strokePath()
            }
        }
        context.restoreGState()

        for s in stickers {
            let w = CGFloat(s.size) * area.width
            guard let img = s.uiImage(pointSize: max(20, w)) else { continue }
            let aspect = img.size.height / max(1, img.size.width)
            let h = w * aspect
            let c = map(CGPoint(x: s.x, y: s.y))
            context.saveGState()
            context.translateBy(x: c.x, y: c.y)
            context.rotate(by: CGFloat(s.rotation * .pi / 180))
            img.draw(in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
            context.restoreGState()
        }
    }
}

/// SwiftUI layer over the photo: shows drawings and stickers, and handles
/// finger drawing (mode .draw) and moving stickers (mode .stickers).
struct DecorationLayer: View {
    enum Mode { case none, draw, stickers }

    let strokes: [Stroke]
    let stickers: [PlacedSticker]
    let mode: Mode
    var ink: Ink = .rojo
    var thick = false
    @Binding var selectedSticker: UUID?
    /// Saves a change with undo.
    var commit: ((inout PhotoEdit) -> Void) -> Void
    /// Changes while a finger moves; `begin` once before, `end` after.
    var live: ((inout PhotoEdit) -> Void) -> Void
    var endLive: () -> Void

    @State private var current: [CGPoint] = []
    /// Where the sticker was when the finger went down (so it doesn't jump to the finger).
    @State private var grab: (id: UUID, x: Double, y: Double)?
    /// Size and turn when a pinch/rotate started.
    @State private var twist: (id: UUID, size: Double, rotation: Double)?

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack(alignment: .topLeading) {
                Canvas { ctx, canvasSize in
                    let all = strokes + (current.isEmpty ? [] : [Stroke(ink: ink, thick: thick, points: current)])
                    for stroke in all { draw(stroke, in: &ctx, size: canvasSize) }
                }
                .allowsHitTesting(false)

                if mode == .draw {
                    Color.white.opacity(0.001)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { v in
                                    let p = CGPoint(x: clamp(v.location.x / size.width), y: clamp(v.location.y / size.height))
                                    current.append(p)
                                }
                                .onEnded { _ in
                                    let stroke = Stroke(ink: ink, thick: thick, points: simplify(current))
                                    current = []
                                    commit { $0.strokes.append(stroke) }
                                }
                        )
                } else if mode == .stickers {
                    Color.white.opacity(0.001)
                        .onTapGesture { selectedSticker = nil }
                }

                ForEach(stickers) { s in
                    let w = CGFloat(s.size) * size.width
                    s.view
                        .frame(width: w, height: w)
                        .overlay {
                            if mode == .stickers && selectedSticker == s.id {
                                RoundedRectangle(cornerRadius: 18)
                                    .stroke(Theme.ink, style: StrokeStyle(lineWidth: 4, dash: [10, 6]))
                                    .padding(-10)
                                    // Big red X: tap to take this sticker off.
                                    .overlay(alignment: .topTrailing) {
                                        Button {
                                            selectedSticker = nil
                                            commit { e in e.stickers.removeAll { $0.id == s.id } }
                                        } label: {
                                            Image(systemName: "xmark")
                                                .font(.system(size: 24, weight: .heavy))
                                                .foregroundStyle(.white)
                                                .frame(width: 52, height: 52)
                                                .background(Theme.coral, in: Circle())
                                                .overlay(Circle().stroke(.white, lineWidth: 4))
                                                .shadow(color: Theme.ink.opacity(0.25), radius: 0, y: 3)
                                        }
                                        .buttonStyle(.plain)
                                        .rotationEffect(.degrees(-s.rotation))
                                        .offset(x: 26, y: -26)
                                        .accessibilityLabel("Quitar")
                                    }
                            }
                        }
                        .rotationEffect(.degrees(s.rotation))
                        .position(x: CGFloat(s.x) * size.width, y: CGFloat(s.y) * size.height)
                        .allowsHitTesting(mode == .stickers)
                        .gesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .named("decorations"))
                                .onChanged { v in
                                    if grab?.id != s.id {
                                        grab = (s.id, s.x, s.y)
                                        selectedSticker = s.id
                                    }
                                    guard let start = grab else { return }
                                    let nx = (start.x + Double(v.translation.width / size.width)).clamped(to: PlacedSticker.positionRange)
                                    let ny = (start.y + Double(v.translation.height / size.height)).clamped(to: PlacedSticker.positionRange)
                                    live { edit in
                                        if let i = edit.stickers.firstIndex(where: { $0.id == s.id }) {
                                            edit.stickers[i].x = nx
                                            edit.stickers[i].y = ny
                                        }
                                    }
                                }
                                .onEnded { _ in
                                    grab = nil
                                    endLive()
                                }
                        )
                        .transition(.scale.combined(with: .move(edge: .top)))
                }
            }
            .frame(width: size.width, height: size.height)
            .coordinateSpace(name: "decorations")
            // Two fingers anywhere on the photo: pinch to resize, turn to rotate the selected sticker.
            .simultaneousGesture(
                MagnifyGesture()
                    .simultaneously(with: RotateGesture())
                    .onChanged { value in
                        guard mode == .stickers,
                              let id = selectedSticker ?? stickers.last?.id,
                              let s = stickers.first(where: { $0.id == id }) else { return }
                        if twist?.id != id {
                            twist = (id, s.size, s.rotation)
                            selectedSticker = id
                        }
                        guard let start = twist else { return }
                        let scale = Double(value.first?.magnification ?? 1)
                        let turn = value.second?.rotation.degrees ?? 0
                        live { edit in
                            if let i = edit.stickers.firstIndex(where: { $0.id == id }) {
                                edit.stickers[i].size = (start.size * scale).clamped(to: PlacedSticker.sizeRange)
                                edit.stickers[i].rotation = start.rotation + turn
                            }
                        }
                    }
                    .onEnded { _ in
                        twist = nil
                        endLive()
                    }
            )
            .animation(.spring(response: 0.4, dampingFraction: 0.6), value: stickers.count)
        }
    }

    private func clamp(_ v: CGFloat) -> CGFloat { min(1, max(0, v)) }

    /// Keeps the stroke light: skips points closer than ~0.3% of the width.
    private func simplify(_ pts: [CGPoint]) -> [CGPoint] {
        guard var last = pts.first else { return [] }
        var out = [last]
        for p in pts.dropFirst() where hypot(p.x - last.x, p.y - last.y) > 0.003 {
            out.append(p)
            last = p
        }
        return out
    }

    private func draw(_ stroke: Stroke, in ctx: inout GraphicsContext, size: CGSize) {
        guard let first = stroke.points.first else { return }
        let width = stroke.widthFraction * size.width
        let style = StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
        func map(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * size.width, y: p.y * size.height) }
        if stroke.points.count == 1 {
            let c = map(first)
            let dot = Path(ellipseIn: CGRect(x: c.x - width / 2, y: c.y - width / 2, width: width, height: width))
            ctx.fill(dot, with: .color(stroke.ink == .arcoiris ? Ink.rainbow(0) : stroke.ink.color))
            return
        }
        if stroke.ink == .arcoiris {
            for i in 1..<stroke.points.count {
                var seg = Path()
                seg.move(to: map(stroke.points[i - 1]))
                seg.addLine(to: map(stroke.points[i]))
                ctx.stroke(seg, with: .color(Ink.rainbow(Double(i) / 60)), style: style)
            }
        } else {
            var path = Path()
            path.move(to: map(first))
            for p in stroke.points.dropFirst() { path.addLine(to: map(p)) }
            ctx.stroke(path, with: .color(stroke.ink.color), style: style)
        }
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self { min(max(self, range.lowerBound), range.upperBound) }
}
