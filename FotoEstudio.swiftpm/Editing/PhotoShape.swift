import SwiftUI

/// Shapes replace cropping: the kid picks a shape and the photo is cut out in it.
enum PhotoShape: String, Codable, CaseIterable, Identifiable {
    case original, square, circle, heart, star, flower, hexagon, cloud

    var id: String { rawValue }

    func name(_ lang: AppLanguage) -> String {
        switch self {
        case .original: return lang == .es ? "Foto entera" : "Whole photo"
        case .square: return lang == .es ? "Cuadrado" : "Square"
        case .circle: return lang == .es ? "Círculo" : "Circle"
        case .heart: return lang == .es ? "Corazón" : "Heart"
        case .star: return lang == .es ? "Estrella" : "Star"
        case .flower: return lang == .es ? "Flor" : "Flower"
        case .hexagon: return lang == .es ? "Hexágono" : "Hexagon"
        case .cloud: return lang == .es ? "Nube" : "Cloud"
        }
    }

    /// The outline of the shape inside a square rect (unit coordinates scaled to rect).
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * w, y: rect.minY + y * h) }
        let center = pt(0.5, 0.5)
        var p = Path()

        switch self {
        case .original:
            p.addRect(rect)

        case .square:
            p.addRoundedRect(in: rect, cornerSize: CGSize(width: w * 0.08, height: h * 0.08))

        case .circle:
            p.addEllipse(in: rect)

        case .heart:
            p.move(to: pt(0.5, 0.96))
            p.addCurve(to: pt(0.0, 0.36), control1: pt(0.17, 0.78), control2: pt(0.0, 0.60))
            p.addCurve(to: pt(0.5, 0.20), control1: pt(0.0, 0.06), control2: pt(0.40, 0.00))
            p.addCurve(to: pt(1.0, 0.36), control1: pt(0.60, 0.00), control2: pt(1.0, 0.06))
            p.addCurve(to: pt(0.5, 0.96), control1: pt(1.0, 0.60), control2: pt(0.83, 0.78))
            p.closeSubpath()

        case .star:
            let points = 5
            let outer = min(w, h) * 0.5
            let inner = outer * 0.48
            for i in 0..<(points * 2) {
                let r = i.isMultiple(of: 2) ? outer : inner
                let angle = -CGFloat.pi / 2 + CGFloat(i) * .pi / CGFloat(points)
                let q = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r * 1.02 + h * 0.03)
                if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
            p.closeSubpath()

        case .flower:
            let petals = 6
            let petalR = min(w, h) * 0.2
            let ring = min(w, h) * 0.3
            for i in 0..<petals {
                let angle = CGFloat(i) * 2 * .pi / CGFloat(petals)
                let c = CGPoint(x: center.x + cos(angle) * ring, y: center.y + sin(angle) * ring)
                p.addEllipse(in: CGRect(x: c.x - petalR, y: c.y - petalR, width: petalR * 2, height: petalR * 2))
            }
            let mid = ring * 0.95
            p.addEllipse(in: CGRect(x: center.x - mid, y: center.y - mid, width: mid * 2, height: mid * 2))

        case .hexagon:
            let r = min(w, h) * 0.5
            for i in 0..<6 {
                let angle = CGFloat(i) * .pi / 3
                let q = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
                if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
            p.closeSubpath()

        case .cloud:
            func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
                p.addEllipse(in: CGRect(x: rect.minX + (x - r) * w, y: rect.minY + (y - r) * h, width: 2 * r * w, height: 2 * r * h))
            }
            circle(0.25, 0.58, 0.22)
            circle(0.45, 0.40, 0.27)
            circle(0.70, 0.47, 0.24)
            circle(0.78, 0.66, 0.18)
            p.addRoundedRect(in: CGRect(x: rect.minX + 0.12 * w, y: rect.minY + 0.55 * h, width: 0.72 * w, height: 0.29 * h),
                             cornerSize: CGSize(width: 0.12 * w, height: 0.12 * h))
        }
        return p
    }
}

/// SwiftUI wrapper so a PhotoShape can be used as a mask or drawn.
struct ShapeMask: Shape {
    var kind: PhotoShape
    func path(in rect: CGRect) -> Path { kind.path(in: rect) }
}
