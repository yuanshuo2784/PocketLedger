import SwiftUI

/// Telegram 式底部液态玻璃 tab 栏：
/// 按住 → 高光块跟手滑动 → 松手果冻回弹吸附到最近一栏
struct LiquidTabBar: View {
    @Binding var selection: Int
    let items: [(title: String, symbol: String)]

    @State private var pillX: CGFloat? = nil
    @State private var pillWidth: CGFloat = 0
    @State private var dragging = false
    @State private var dragTarget: Int? = nil

    var body: some View {
        GeometryReader { geo in
            let count = max(items.count, 1)
            let sidePad: CGFloat = 6
            let usable = geo.size.width - sidePad * 2
            let slotWidth = usable / CGFloat(count)
            let baseX = sidePad + slotWidth * CGFloat(selection)

            ZStack(alignment: .topLeading) {
                // ── 玻璃底 ──
                tabBackground

                // ── 液态高光块 ──
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.90), Color.white.opacity(0.58)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.95), lineWidth: 1)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .strokeBorder(
                                LinearGradient(colors: [Color.white, Color.clear],
                                               startPoint: .top, endPoint: .center),
                                lineWidth: 1.8
                            )
                    }
                    .frame(width: slotWidth, height: geo.size.height - 12)
                    .offset(x: (pillX ?? baseX), y: 6)
                    .shadow(color: Color(hex: "#1A4032").opacity(0.10), radius: 6, y: 4)
                    .shadow(color: Color(hex: "#1A4032").opacity(0.05), radius: 2, y: 1)

                // ── 每个 tab ──
                HStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        tabItem(index: index, item: item)
                            .frame(width: slotWidth)
                    }
                }
                .padding(.horizontal, sidePad)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in
                        handleDrag(value: value, geo: geo, slotWidth: slotWidth,
                                   baseX: baseX, count: count)
                    }
                    .onEnded { _ in
                        finishDrag(slotWidth: slotWidth, baseX: baseX)
                    }
            )
            .onChange(of: selection) { _, _ in
                guard !dragging else { return }
                withAnimation(Motion.snap) {
                    pillX = baseX
                }
            }
        }
        .frame(height: 64)
        .glassCard(corner: 32, tintOpacity: 0.30)
    }

    // MARK: - 玻璃底

    private var tabBackground: some View {
        ZStack {
            LiquidBlur(style: .systemUltraThinMaterialLight,
                       tint: .white, tintOpacity: 0.22)
            LinearGradient(
                colors: [Color.white.opacity(0.42), Color.white.opacity(0.22)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
    }

    // MARK: - 单个 tab

    private func tabItem(index: Int, item: (title: String, symbol: String)) -> some View {
        let active = (dragTarget ?? selection) == index
        return VStack(spacing: 3) {
            Image(systemName: item.symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 20, height: 20)
            Text(item.title)
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(active ? Theme.tealDeep : Color(hex: "#9EADA7"))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .scaleEffect(dragging && active ? 0.90 : 1)
        .animation(Motion.jelly(), value: active)
        .animation(Motion.press, value: dragging)
    }

    // MARK: - 手势

    private func handleDrag(value: DragGesture.Value, geo: GeometryProxy,
                            slotWidth: CGFloat, baseX: CGFloat, count: Int) {
        if !dragging {
            dragging = true
            Haptics.tap()
        }
        let sidePad: CGFloat = 6
        let half = slotWidth / 2
        let raw = min(max(value.location.x - half, sidePad), geo.size.width - sidePad - slotWidth)

        pillX = raw

        // 判断当前覆盖哪一栏
        let index = min(max(Int((value.location.x - sidePad) / slotWidth), 0), count - 1)
        if dragTarget != index {
            dragTarget = index
            Haptics.dragTick()
        }
    }

    private func finishDrag(slotWidth: CGFloat, baseX: CGFloat) {
        let target = dragTarget ?? selection
        dragging = false
        dragTarget = nil

        withAnimation(Motion.jelly()) {
            pillX = nil
            selection = target
        }
        Haptics.select()
    }
}
