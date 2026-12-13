import SwiftUI

struct OverviewView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                header
                heroCard
                quickStats
                budgetCard
                recentSection
                Color.clear.frame(height: 24)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .onAppear {
            withAnimation(Motion.soft.delay(0.05)) { appeared = true }
        }
    }

    // MARK: - 顶部

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text(DateKey.monthShort(store.selectedMonth))
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
                Text("\(DateKey.yearLabel(store.selectedMonth)) · 第 \(DateKey.weekOfYear(store.selectedMonth)) 周")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
            }

            Spacer()

            HStack(spacing: 8) {
                roundButton(symbol: "chevron.left") {
                    store.shiftMonth(-1)
                }
                roundButton(symbol: "chevron.right") {
                    store.shiftMonth(1)
                }
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
    }

    private func roundButton(symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.sub)
                .frame(width: 36, height: 36)
                .glassCard(corner: 18, tintOpacity: 0.45)
        }
        .buttonStyle(SpringButtonStyle())
    }

    // MARK: - 主卡

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("本月结余")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.sub)
                Spacer()
                if let ratio = store.balanceChangeRatio {
                    HStack(spacing: 4) {
                        Image(systemName: ratio >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 9, weight: .bold))
                        Text(String(format: "%+.1f%%", ratio * 100))
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(ratio >= 0 ? Theme.tealDeep : Theme.coralDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background {
                        Capsule().fill(ratio >= 0 ? Theme.tealSoft.opacity(0.9)
                                                  : Theme.coralSoft.opacity(0.9))
                    }
                }
            }
            .padding(.bottom, 10)

            RollingNumber(value: store.monthBalance)
                .padding(.bottom, 18)

            HStack(spacing: 10) {
                metricItem(title: "收入", value: store.monthIncome,
                           tint: Theme.tealDeep, soft: Theme.tealSoft,
                           symbol: "arrow.down")
                metricItem(title: "支出", value: store.monthExpense,
                           tint: Theme.coralDeep, soft: Theme.coralSoft,
                           symbol: "arrow.up")
            }
        }
        .padding(20)
        .glassCard(corner: 24)
        .scaleEffect(appeared ? 1 : 0.96)
        .opacity(appeared ? 1 : 0)
    }

    private func metricItem(title: String, value: Int, tint: Color,
                            soft: Color, symbol: String) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().fill(tint.opacity(0.22))
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(tint)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                RollingNumber(value: value,
                              font: .system(size: 14, weight: .bold, design: .rounded),
                              color: tint)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(soft.opacity(0.85))
        }
    }

    // MARK: - 小卡

    private var quickStats: some View {
        HStack(spacing: 12) {
            miniCard(title: "今日支出", value: Money.text(store.todaySpent),
                     symbol: "arrow.up", tint: Theme.coral)
            miniCard(title: "本月笔数", value: "\(store.monthEntries.count) 笔",
                     symbol: "list.bullet", tint: Theme.sky)
        }
    }

    private func miniCard(title: String, value: String,
                          symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: symbol).font(.system(size: 9, weight: .bold))
                    .foregroundStyle(tint)
                Text(title).font(.system(size: 11)).foregroundStyle(Theme.sub)
            }
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassCard(corner: 24)
    }

    // MARK: - 预算

    @ViewBuilder
    private var budgetCard: some View {
        if let total = store.totalBudget, total > 0 {
            VStack(spacing: 10) {
                HStack {
                    Text("\(DateKey.monthShort(store.selectedMonth))预算")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    Text("还剩 \(Money.text(store.budgetRemaining))")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(store.budgetProgress > 0.9 ? Theme.coralDeep : Theme.tealDeep)
                }
                LiquidBar(
                    progress: store.budgetProgress,
                    tint: LinearGradient(
                        colors: store.budgetProgress > 0.9
                            ? [Theme.coral, Theme.coralDeep]
                            : [Color(hex: "#37CBBB"), Color(hex: "#1D9E92")],
                        startPoint: .leading, endPoint: .trailing
                    )
                )
                HStack {
                    Text("已花 \(Money.text(store.monthExpense)) / \(Money.text(total))")
                    Spacer()
                    Text("\(Int(store.budgetProgress * 100))%")
                }
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
            }
            .padding(18)
            .glassCard(corner: 24)
        }
    }

    // MARK: - 最近

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("最近记录")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text("查看全部")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 2)

            let recent = Array(store.monthEntries.sorted { $0.date > $1.date }.prefix(4))
            if recent.isEmpty {
                Text("本月还没有记账")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(recent.enumerated()), id: \.element.id) { index, entry in
                        EntryRow(entry: entry)
                        if index != recent.count - 1 {
                            Rectangle()
                                .fill(Theme.hairline)
                                .frame(height: 1)
                                .padding(.leading, 58)
                        }
                    }
                }
                .glassCard(corner: 20)
            }
        }
    }
}
