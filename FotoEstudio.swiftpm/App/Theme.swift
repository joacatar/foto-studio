import SwiftUI
import UIKit

/// Colors and sizes from the screen design (pantallas-v1).
enum Theme {
    static let background = Color(hex: 0xFFF7EC)
    static let ink = Color(hex: 0x2A2440)
    static let muted = Color(hex: 0x6B6280)
    static let line = Color(hex: 0xF1E8DA)
    static let coral = Color(hex: 0xFF6F59)
    static let yellow = Color(hex: 0xFFC93C)
    static let blue = Color(hex: 0x49A6F2)
    static let green = Color(hex: 0x38B87C)
    static let rose = Color(hex: 0xE0577A)
    static let purple = Color(hex: 0x8E6CF0)
    static let brown = Color(hex: 0xB77B4B)

    /// Minimum size of anything the kid taps.
    static let tap: CGFloat = 76

    static func font(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func uiFont(_ size: CGFloat, _ weight: UIFont.Weight = .bold) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let rounded = base.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: rounded, size: size)
        }
        return base
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// The design's chunky "key cap" look: solid shadow straight down, pushes in when pressed.
struct KeyCapStyle: ButtonStyle {
    var color: Color
    var radius: CGFloat = 24
    var foreground: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground)
            .background(color, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: Theme.ink.opacity(0.18), radius: 0, y: configuration.isPressed ? 1 : 5)
            .offset(y: configuration.isPressed ? 4 : 0)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// A rail tool: 76 pt colored square with its name under it. `on` draws a ring.
struct RailButton: View {
    let title: String
    let symbol: String
    let color: Color
    var on: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: Theme.tap, height: Theme.tap)
                    .background(color, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(on ? Theme.ink : .clear, lineWidth: 4)
                            .padding(-6)
                    )
                    .shadow(color: Theme.ink.opacity(0.18), radius: 0, y: 5)
                Text(title)
                    .font(Theme.font(14))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
            }
            .frame(width: 96)
        }
        .buttonStyle(.plain)
    }
}
