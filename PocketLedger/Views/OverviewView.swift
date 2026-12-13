import SwiftUI

struct OverviewView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                monthHeader
                balanceCard
                quickStats
                budgetCard
                recentSection
                Color.clear.frame(height: 110)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.85).delay(0.05)) {
                appeared = true
            }
        }
    }

    // MARK: - 月份切换

    private var monthHeader: some View {
        HStack {
            Button {
                store.shiftMonth(-1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .bold))
                    .frame(width: 36, height: 36)
                    .liquidGlass(Circle(), intensity: 0.5)
            }

            Spacer()
            VStack(spacing: 2) {
                Text(DateKey.monthTitle(store.selectedMonth))
                    .font(.system(.headline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                Text("本月账本")
                    .font(.caption2)
                    .foregroundStyle(Theme.tertiaryText)
            }
            Spacer()

            Button {
                store.shiftMonth(1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .bold))
                    .frame(width: 36, height: 36)
                    .liquidGlass(Circle(), intensity: 0.5)
            }
        }
        .foregroundStyle(.white)
    }

    // MARK: - 主卡

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("本月结余")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(Theme.secondaryText)
                Spacer()
                Text("净资产 \(Money.text(store.netWorth))")
                    .font(.caption2)
                    .foregroundStyle(Theme.tertiaryText)
            }

            AnimatedNumber(value: store.monthBalance,
                           font: .system(size: 40, weight: .bold, design: .rounded))

            HStack(spacing: 12) {
                metric(title: "收入", value: store.monthIncome, tint: Theme.income, symbol: "arrow.down.left")
                metric(title: "支出", value: store.monthExpense, tint: Theme.expense, symbol: "arrow.up.right")
            }
        }
        .padding(20)
        .liquidGlassCard()
        .scaleEffect(appeared ? 1 : 0.94)
        .opacity(appeared ? 1 : 0)
    }

    private func metric(title: String, value: Int, tint: Color, symbol: String) -> some View {
        HStack(spacing: 10) {
            CategoryBadge(symbol: symbol, color: tint, size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.caption2).foregroundStyle(Theme.tertiaryText)
                Text(Money.text(value))
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(tint)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.05))
        }
    }

    // MARK: - 今日

    private var quickStats: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("今日支出").font(.caption2).foregroundStyle(Theme.tertiaryText)
                Text(Money.text(store.todaySpent))
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .liquidGlassCard()

            VStack(alignment: .leading, spacing: 6) {
                Text("本月笔数").font(.caption2).foregroundStyle(Theme.tertiaryText)
                Text("\(store.monthEntries.count) 笔")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .liquidGlassCard()
        }
    }

    // MARK: - 预算

    @ViewBuilder
    private var budgetCard: some View {
        if let total = store.totalBudget, total > 0 {
            let used = Double(store.monthExpense) / Double(total)
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("本月预算").font(.system(.subheadline, design: .rounded)).foregroundStyle(Theme.secondaryText)
                    Spacer()
                    Text("\(Int(used * 100))%").font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(used > 0.9 ? Theme.expense : Theme.income)
                }

                ProgressRing(progress: used, tint: used > 0.9 ? Theme.expense : Theme.accent)
                    .frame(width: 74, height: 74)
                    .frame(maxWidth: .infinity)

                HStack {
                    Text("已花 \(Money.text(store.monthExpense))")
                    Spacer()
                    Text("剩余 \(Money.text(max(0, total - store.monthExpense)))")
                }
                .font(.caption)
                .foregroundStyle(Theme.tertiaryText)
            }
            .padding(18)
            .liquidGlassCard()
        }
    }

    // MARK: - 最近

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("最近记录").font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(store.monthEntries.count) 条").font(.caption2).foregroundStyle(Theme.tertiaryText)
            }

            let recent = Array(store.monthEntries.sorted { $0.date > $1.date }.prefix(5))

            if recent.isEmpty {
                Text("本月还没有记账，点 + 开个头。")
                    .font(.footnote)
                    .foregroundStyle(Theme.tertiaryText)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 24)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(recent.enumerated()), id: \.element.id) { index, entry in
                        EntryRow(entry: entry)
                        if index != recent.count - 1 {
                            Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 56)
                        }
                    }
                }
                .liquidGlassCard()
            }
        }
    }
}
