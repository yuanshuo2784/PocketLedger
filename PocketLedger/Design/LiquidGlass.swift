import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - 液态玻璃（UIKit 桥接，磨砂强度可调）

struct LiquidBlur: UIViewRepresentable {
    var style: UIBlurEffect.Style = .systemUltraThinMaterialLight
    var intensity: CGFloat = 1.0
    var tint: Color = .white
    var tintOpacity: Double = 0.5

    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: UIBlurEffect(style: style))
        view.isUserInteractionEnabled = false

        let tintView = UIView()
        tintView.backgroundColor = UIColor(tint).withAlphaComponent(tintOpacity)
        tintView.translatesAutoresizingMaskIntoConstraints = false
        view.contentView.addSubview(tintView)
        NSLayoutConstraint.activate([
            tintView.topAnchor.constraint(equalTo: view.contentView.topAnchor),
            tintView.bottomAnchor.constraint(equalTo: view.contentView.bottomAnchor),
            tintView.leadingAnchor.constraint(equalTo: view.contentView.leadingAnchor),
            tintView.trailingAnchor.constraint(equalTo: view.contentView.trailingAnchor)
        ])
        return view
    }

    func updateUIView(_ view: UIVisualEffectView, context: Context) {
        view.effect = UIBlurEffect(style: style)
        view.contentView.subviews.first?.backgroundColor = UIColor(tint).withAlphaComponent(tintOpacity)
    }
}

// MARK: - 玻璃卡

struct GlassCard<S: InsettableShape>: ViewModifier {
    var shape: S
    var blur: CGFloat = 26
    var tintOpacity: Double = 0.52
    var strokeOpacity: Double = 0.66
    var shadow: Bool = true

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    LiquidBlur(style: .systemUltraThinMaterialLight,
                               intensity: blur,
                               tint: .white,
                               tintOpacity: tintOpacity)
                    LinearGradient(
                        colors: [Color.white.opacity(tintOpacity),
                                 Color.white.opacity(tintOpacity * 0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .clipShape(shape)
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(strokeOpacity),
                                 Color.white.opacity(strokeOpacity * 0.28)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            }
            .overlay {
                // 顶部弧形高光，模拟玻璃反射
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.92), Color.clear],
                        startPoint: .top, endPoint: .center
                    ),
                    lineWidth: 1
                )
                .blendMode(.plusLighter)
                .opacity(0.7)
            }
            .shadow(color: Color(hex: "#1A4032").opacity(shadow ? 0.08 : 0),
                    radius: shadow ? 13 : 0, x: 0, y: 10)
    }
}

extension View {
    func glassCard<S: InsettableShape>(_ shape: S,
                                       tintOpacity: Double = 0.52,
                                       strokeOpacity: Double = 0.66) -> some View {
        modifier(GlassCard(shape: shape, tintOpacity: tintOpacity, strokeOpacity: strokeOpacity))
    }

    func glassCard(corner: CGFloat = 24, tintOpacity: Double = 0.52) -> some View {
        modifier(GlassCard(shape: RoundedRectangle(cornerRadius: corner, style: .continuous),
                           tintOpacity: tintOpacity))
    }
}

// MARK: - 数字滚动

struct RollingNumber: View {
    var value: Int
    var font: Font = .system(size: 42, weight: .bold, design: .rounded)
    var color: Color = Theme.ink
    var prefix: String = ""
    var suffix: String = ""

    init(value: Int,
         font: Font = .system(size: 42, weight: .bold, design: .rounded),
         color: Color = Theme.ink,
         prefix: String = "",
         suffix: String = "") {
        self.value = value
        self.font = font
        self.color = color
        self.prefix = prefix
        self.suffix = suffix
    }

    var body: some View {
        Text(prefix + Money.text(value) + suffix)
            .font(font)
            .foregroundStyle(color)
            .monospacedDigit()
            .contentTransition(.numericText())
            .animation(Motion.soft, value: value)
    }
}

// MARK: - 进度条

struct LiquidBar: View {
    var progress: Double
    var tint: LinearGradient
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(hex: "#16211D").opacity(0.07))
                Capsule()
                    .fill(tint)
                    .frame(width: max(4, geo.size.width * min(1, max(0, progress))))
                    .animation(Motion.soft, value: progress)
            }
        }
        .frame(height: height)
    }
}

// MARK: - 分类徽标

struct ToneBadge: View {
    var symbol: String
    var color: Color
    var soft: Color
    var size: CGFloat = 34

    var body: some View {
        ZStack {
            Circle().fill(soft)
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(color)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - 可按压容器（带弹簧缩放）

struct Pressable<Content: View>: View {
    let action: () -> Void
    let content: Content

    init(action: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.action = action
        self.content = content()
    }

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            content
        }
        .buttonStyle(SpringButtonStyle(scale: 0.97))
    }
}

struct SpringButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

// MARK: - 主按钮（通栏玻璃胶囊）

struct PrimaryGlassButton: View {
    var title: String
    var symbol: String = "plus"
    var action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button(action: {
            Haptics.tap()
            action()
        }) {
            HStack(spacing: 9) {
                ZStack {
                    Circle().fill(Color.white.opacity(0.26))
                    Image(systemName: symbol)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: 30, height: 30)

                Text(title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .tracking(1.5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .background {
                ZStack {
                    LinearGradient(
                        colors: [Color(hex: "#3ACFC0"), Color(hex: "#22AFA0"), Color(hex: "#178F82")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    // 表面流动高光
                    RadialGradient(
                        colors: [Color.white.opacity(0.48), Color.clear],
                        center: UnitPoint(x: 0.2, y: -0.08),
                        startRadius: 0, endRadius: 180
                    )
                    RadialGradient(
                        colors: [Color.white.opacity(0.22), Color.clear],
                        center: UnitPoint(x: 0.86, y: 1.16),
                        startRadius: 0, endRadius: 140
                    )
                }
            }
            .clipShape(Capsule())
            .overlay {
                Capsule().strokeBorder(Color.white.opacity(0.40), lineWidth: 1)
            }
            .overlay {
                Capsule()
                    .strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(0.62), Color.clear],
                                       startPoint: .top, endPoint: .center),
                        lineWidth: 1.6
                    )
            }
            .shadow(color: Color(hex: "#178F82").opacity(0.32), radius: 16, x: 0, y: 10)
            .shadow(color: Color(hex: "#178F82").opacity(0.20), radius: 4, x: 0, y: 2)
            .scaleEffect(pressed ? 0.972 : 1)
            .animation(Motion.press, value: pressed)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in if !pressed { pressed = true } }
                .onEnded { _ in pressed = false }
        )
        // 超大热区：向外扩 14pt
        .contentShape(Capsule().inset(by: -14))
    }
}
