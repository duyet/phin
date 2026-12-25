import SwiftUI

enum Theme {
    static let paper = Color("Paper")
    static let espresso = Color(red: 0.20, green: 0.11, blue: 0.07)
    static let cocoa = Color(red: 0.42, green: 0.27, blue: 0.18)
    static let copper = Color(red: 0.70, green: 0.29, blue: 0.13)
    static let leaf = Color(red: 0.16, green: 0.38, blue: 0.34)
    static let gold = Color(red: 0.88, green: 0.62, blue: 0.16)
    static let cream = Color(red: 1.00, green: 0.97, blue: 0.90)
}

enum Links {
    static let privacy = URL(string: "https://duyet.github.io/phin/privacy.html")!
    static let support = URL(string: "https://duyet.github.io/phin/support.html")!
}

extension View {
    /// Paper card that sits on the painted background.
    func card(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(Theme.cream.opacity(0.95), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Theme.espresso.opacity(0.10), lineWidth: 1)
            }
            .shadow(color: Theme.espresso.opacity(0.22), radius: 10, y: 5)
    }
}

struct FilledButtonStyle: ButtonStyle {
    var color: Color = Theme.copper

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .serif))
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(color, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .contentShape(Capsule())
    }
}

struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .serif))
            .foregroundStyle(Theme.espresso)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Theme.espresso.opacity(configuration.isPressed ? 0.16 : 0.08), in: Capsule())
            .contentShape(Capsule())
    }
}

/// Round button that floats over the scene.
struct RoundIcon: View {
    let name: String

    var body: some View {
        Image(systemName: name)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(Theme.cream)
            .frame(width: 44, height: 44)
            .background(Theme.espresso.opacity(0.55), in: Circle())
            .contentShape(Circle())
    }
}

struct Stars: View {
    let count: Int
    var size: CGFloat = 14

    var body: some View {
        HStack(spacing: size * 0.2) {
            ForEach(0..<3, id: \.self) { index in
                Image(systemName: index < count ? "star.fill" : "star")
                    .font(.system(size: size, weight: .semibold))
                    .foregroundStyle(index < count ? Theme.gold : Theme.cocoa.opacity(0.45))
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(count) of 3 stars")
    }
}
