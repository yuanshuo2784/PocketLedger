import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var selectedCategory: UUID?
    @State private var ringProgress: Double = 0

    private var data: [(category: CategoryItem, total: Int)] { store.expenseByCategory }

    private var total: Int { data.reduce(0) { $0 + $1.total } }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                if data.isEmpty {
                    emptyState
                } else {
                    donutCard
                    breakdownCard
                }
                Color.clear.frame(height: 120)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.9).delay(0.1)) {
                ringProgress = 1
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(DateKey.monthTitle(store.selectedMonth))
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                Text("支出构成")
                    .font(.caption2)
                    .foregroundStyle(Theme.tertiaryText)
            }
            Spacer()
        }
    }

    private var donutCard: some View {
        VStack(spacing: 16) {
            ZStack {
                ForEach(Array(data.enumerated()), id: \.element.category.id) { index, item in
                    let start = startAngle(at: index)
                    let end = start + sweep(for: item.total)
                    Circle()
                        .trim(from: start * ringProgress, to: end * ringProgress)
                        .stroke(item.category.color,
                                style: StrokeStyle(lineWidth: selectedCategory == item.category.id ? 26 : 20,
                                                   lineCap: .butt))
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: selectedCategory)
                }
                VStack(spacing: 2) {
                    Text(selectedName)
                        .font(.caption2)
                        .foregroundStyle(Theme.tertiaryText)
                    Text(Money.text(selectedValue))
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                }
            }
            .frame(width: 210, height: 210)
            .padding(.top, 8)

            HStack(spacing: 16) {
                Text("总支出 \(Money.text(total))")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                Text("占比 \(selectedPercent)%")
                    .font(.caption)
                    .foregroundStyle(Theme.tertiaryText)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .liquidGlassCard()
    }

    private var breakdownCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(data.enumerated()), id: \.element.category.id) { index, item in
                Button {
                    SoftHaptics.tap()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        selectedCategory = selectedCategory == item.category.id ? nil : item.category.id
                    }
                } label: {
                    HStack(spacing: 12) {
                        CategoryBadge(symbol: item.category.symbol, color: item.category.color, size: 36)
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(item.category.name)
                                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(Money.text(item.total))
                                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                    .foregroundStyle(item.category.color)
                            }
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.07))
                                    Capsule()
                                        .fill(item.category.color.opacity(0.85))
                                        .frame(width: max(4, geo.size.width * ratio(item.total)))
                                }
                            }
                            .frame(height: 5)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                if index != data.count - 1 {
                    Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 64)
                }
            }
        }
        .liquidGlassCard()
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.pie")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Theme.tertiaryText)
            Text("本月还没有支出")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 90)
    }

    // MARK: - 计算

    private func ratio(_ value: Int) -> Double {
        total == 0 ? 0 : Double(value) / Double(total)
    }

    private func sweep(for value: Int) -> Double {
        max(0.004, ratio(value))
    }

    private func startAngle(at index: Int) -> Double {
        data.prefix(index).reduce(0) { $0 + sweep(for: $1.total) }
    }

    private var selectedName: String {
        if let id = selectedCategory, let item = data.first(where: { $0.category.id == id }) {
            return item.category.name
        }
        return "全部支出"
    }

    private var selectedValue: Int {
        if let id = selectedCategory, let item = data.first(where: { $0.category.id == id }) {
            return item.total
        }
        return total
    }

    private var selectedPercent: Int {
        total == 0 ? 0 : Int(round(Double(selectedValue) / Double(total) * 100))
    }
}
