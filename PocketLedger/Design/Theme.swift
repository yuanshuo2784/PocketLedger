import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum Theme {
    static let teal = Color(hex: "#2BB3A3")
    static let tealDeep = Color(hex: "#178F82")
    static let tealSoft = Color(hex: "#E2F5F3")
    static let coral = Color(hex: "#FF7A5C")
    static let coralDeep = Color(hex: "#F2603C")
    static let coralSoft = Color(hex: "#FFEDE8")
    static let sky = Color(hex: "#4C9BE8")
    static let skySoft = Color(hex: "#E8F2FD")
    static let amber = Color(hex: "#F2B23C")
    static let amberDeep = Color(hex: "#D99114")
    static let amberSoft = Color(hex: "#FDF2DF")
    static let violet = Color(hex: "#8C7BF0")
    static let violetSoft = Color(hex: "#EFECFD")

    static let ink = Color(hex: "#16211D")
    static let sub = Color(hex: "#5C6B65")
    static let muted = Color(hex: "#93A29C")
    static let hairline = Color(hex: "#16211D").opacity(0.06)

    static let screenTop = Color(hex: "#F8FCFB")
    static let screenMid = Color(hex: "#EEF7F5")
    static let screenBottom = Color(hex: "#E4F0EE")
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

// MARK: - 触感

enum Haptics {
    static func tap() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.7)
        #endif
    }

    static func select() {
        #if canImport(UIKit)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }

    static func success() {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }

    static func dragTick() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.45)
        #endif
    }
}

// MARK: - 动画常量（与 HTML 预览一致）

enum Motion {
    /// 果冻回弹：过冲 56%
    static func jelly() -> Animation {
        .interpolatingSpring(stiffness: 320, damping: 22)
    }

    static let snap = Animation.spring(response: 0.42, dampingFraction: 0.62)
    static let soft = Animation.spring(response: 0.45, dampingFraction: 0.85)
    static let press = Animation.spring(response: 0.28, dampingFraction: 0.72)
    static let fade = Animation.easeInOut(duration: 0.22)
}

// MARK: - 背景：四团流动光斑

struct AmbientBackdrop: View {
    @State private var animate = false

    private struct Blob {
        let color: Color
        let size: CGFloat
        let offset: CGSize
        let drift: CGSize
        let duration: Double
        let reverse: Bool
    }

    private let blobs: [Blob] = [
        Blob(color: Color(hex: "#2BB3A3").opacity(0.42), size: 370,
             offset: CGSize(width: -150, height: -140),
             drift: CGSize(width: 48, height: 58), duration: 19, reverse: false),
        Blob(color: Color(hex: "#2E92D4").opacity(0.38), size: 330,
             offset: CGSize(width: 250, height: 180),
             drift: CGSize(width: -52, height: 46), duration: 23, reverse: false),
        Blob(color: Color(hex: "#FF7A5C").opacity(0.26), size: 290,
             offset: CGSize(width: -100, height: 520),
             drift: CGSize(width: 48, height: 58), duration: 27, reverse: true),
        Blob(color: Color(hex: "#8C7BF0").opacity(0.30), size: 270,
             offset: CGSize(width: 260, height: 620),
             drift: CGSize(width: -52, height: 46), duration: 31, reverse: true)
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [Theme.screenTop, Theme.screenMid, Theme.screenBottom],
                    startPoint: .top, endPoint: .bottom
                )

                ForEach(Array(blobs.enumerated()), id: \.offset) { _, blob in
                    Circle()
                        .fill(blob.color)
                        .frame(width: blob.size, height: blob.size)
                        .blur(radius: 58)
                        .offset(
                            x: blob.offset.width + (animate ? blob.drift.width : 0),
                            y: blob.offset.height + (animate ? blob.drift.height : 0)
                        )
                        .scaleEffect(animate ? 1.10 : 1.0)
                        .animation(
                            .easeInOut(duration: blob.duration)
                            .repeatForever(autoreverses: true),
                            value: animate
                        )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .onAppear { animate = true }
    }
}
