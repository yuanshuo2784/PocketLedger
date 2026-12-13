import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum Theme {
    static let accent = Color(hex: "#5B5BD6")
    static let income = Color(hex: "#34C759")
    static let expense = Color(hex: "#FF3B30")
    static let transfer = Color(hex: "#0A84FF")

    static let bgTop = Color(hex: "#0B0B0F")
    static let bgBottom = Color(hex: "#15151C")

    static let cardStroke = Color.white.opacity(0.10)
    static let secondaryText = Color.white.opacity(0.58)
    static let tertiaryText = Color.white.opacity(0.34)
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r, g, b, a: Double
        switch cleaned.count {
        case 8:
            r = Double((value & 0xFF000000) >> 24) / 255
            g = Double((value & 0x00FF0000) >> 16) / 255
            b = Double((value & 0x0000FF00) >> 8) / 255
            a = Double(value & 0x000000FF) / 255
        default:
            r = Double((value & 0xFF0000) >> 16) / 255
            g = Double((value & 0x00FF00) >> 8) / 255
            b = Double(value & 0x0000FF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

// MARK: - 背景

struct AmbientBackground: View {
    @State private var phase: Double = 0

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bgTop, Theme.bgBottom],
                           startPoint: .top, endPoint: .bottom)

            // 两团缓慢流动的色团，模拟液态呼吸感
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(Theme.accent.opacity(0.34))
                        .frame(width: geo.size.width * 0.9)
                        .blur(radius: 90)
                        .offset(x: -geo.size.width * 0.28 + CGFloat(sin(phase)) * 24,
                                y: -geo.size.height * 0.22 + CGFloat(cos(phase * 0.82)) * 30)

                    Circle()
                        .fill(Theme.transfer.opacity(0.22))
                        .frame(width: geo.size.width * 0.7)
                        .blur(radius: 80)
                        .offset(x: geo.size.width * 0.32 + CGFloat(cos(phase * 0.7)) * 26,
                                y: geo.size.height * 0.28 + CGFloat(sin(phase * 1.1)) * 22)
                }
            }
            .ignoresSafeArea()
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.linear(duration: 26).repeatForever(autoreverses: true)) {
                phase = .pi * 2
            }
        }
    }
}

// MARK: - 触摸反馈

struct SoftHaptics {
    static func tap() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        #endif
    }

    static func success() {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }
}
