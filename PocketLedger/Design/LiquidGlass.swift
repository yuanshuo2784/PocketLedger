import SwiftUI

/// 液态玻璃卡片：半透明底 + 高光描边 + 内阴影，iOS 17 用原生材质，低版本回退。
struct LiquidGlass<S: InsettableShape>: ViewModifier {
    var shape: S
    var intensity: Double = 1.0

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(Color.white.opacity(0.045 * intensity))
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.34), Color.white.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            }
            .clipShape(shape)
            .shadow(color: .black.opacity(0.4), radius: 18, x: 0, y: 10)
    }
}

extension View {
    func liquidGlass<S: InsettableShape>(_ shape: S, intensity: Double = 1.0) -> some View {
        modifier(LiquidGlass(shape: shape, intensity: intensity))
    }

    func liquidGlassCard() -> some View {
        liquidGlass(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

/// 胶囊形按钮，带按压回弹
struct LiquidButtonStyle: ButtonStyle {
    var tint: Color = Theme.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, design: .rounded).weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background {
                Capsule().fill(tint.opacity(configuration.isPressed ? 0.55 : 0.85))
            }
            .overlay {
                Capsule().strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

/// 按压缩放 + 点击反馈的通用容器
struct PressableCard<Content: View>: View {
    let action: () -> Void
    let content: Content

    init(action: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.action = action
        self.content = content()
    }

    var body: some View {
        Button {
            SoftHaptics.tap()
            action()
        } label: {
            content
        }
        .buttonStyle(SoftScaleStyle())
    }
}

struct SoftScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

// MARK: - 数字滚动动画

struct AnimatedNumber: View {
    var value: Int
    var font: Font = .system(size: 34, weight: .bold, design: .rounded)
    var suffix: String = ""

    @State private var displayed: Int = 0

    init(value: Int,
         font: Font = .system(size: 34, weight: .bold, design: .rounded),
         suffix: String = "") {
        self.value = value
        self.font = font
        self.suffix = suffix
    }

    var body: some View {
        Text(Money.text(displayed) + suffix)
            .font(font)
            .foregroundStyle(.white)
            .contentTransition(.numericText())
            .animation(.spring(response: 0.6, dampingFraction: 0.85), value: displayed)
            .onAppear { displayed = value }
            .onChange(of: value) { _, newValue in
                withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) {
                    displayed = newValue
                }
            }
    }
}

// MARK: - 进度环

struct ProgressRing: View {
    var progress: Double
    var tint: Color
    var lineWidth: CGFloat = 10

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.10), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(
                    LinearGradient(colors: [tint, tint.opacity(0.55)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.7, dampingFraction: 0.85), value: progress)
        }
    }
}

// MARK: - 分类图标

struct CategoryBadge: View {
    var symbol: String
    var color: Color
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.18))
            Circle()
                .strokeBorder(color.opacity(0.35), lineWidth: 1)
            Image(systemName: symbol)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(color)
        }
        .frame(width: size, height: size)
    }
}
