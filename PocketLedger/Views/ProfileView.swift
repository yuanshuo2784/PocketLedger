import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var exportURL: URL?
    @State private var budgetField = ""
    @State private var editingBudget = false
    @State private var showingNewCategory = false
    @State private var newCategoryName = ""
    @State private var newCategoryKind: EntryKind = .expense

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                header
                profileCard
                accountsCard
                budgetCard
                categoriesCard
                dataCard
                Color.clear.frame(height: 24)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
        .alert("设置\(DateKey.monthShort(store.selectedMonth))预算", isPresented: $editingBudget) {
            TextField("金额", text: $budgetField)
                .keyboardType(.decimalPad)
            Button("保存") {
                if let cents = Money.cents(from: budgetField) {
                    store.setBudget(cents)
                    Haptics.success()
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("留空或填 0 表示不设预算")
        }
        .alert("新建分类", isPresented: $showingNewCategory) {
            TextField("分类名", text: $newCategoryName)
            Button("创建") {
                let name = newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { return }
                store.addCategory(
                    CategoryItem(
                        name: name,
                        symbol: newCategoryKind == .income ? "banknote.fill" : "tag.fill",
                        toneRaw: newCategoryKind == .income ? Tone.teal.rawValue : Tone.amber.rawValue,
                        kind: newCategoryKind
                    )
                )
                newCategoryName = ""
                Haptics.success()
            }
            Button("取消", role: .cancel) {}
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("我的")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("本地账本 · 不上传")
                .font(.system(size: 12))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
        .padding(.bottom, 4)
    }

    private var profileCard: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Theme.teal, Color(hex: "#2E92D4")],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "yensign.circle.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 54, height: 54)
            .shadow(color: Color(hex: "#2E92D4").opacity(0.28), radius: 9, y: 5)

            VStack(alignment: .leading, spacing: 4) {
                Text("我的账本")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text("净资产 \(Money.text(store.netWorth)) · \(store.entries.count) 笔记录")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .padding(18)
        .glassCard(corner: 24)
    }

    private var accountsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("账户余额")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .padding(.bottom, 14)

            ForEach(Array(store.accounts.enumerated()), id: \.element.id) { _, account in
                HStack(spacing: 12) {
                    ToneBadge(symbol: account.symbol, color: account.color,
                              soft: account.softColor, size: 34)
                    Text(account.name)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    let value = store.balance(of: account)
                    Text(Money.text(value))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(value < 0 ? Theme.coralDeep : Theme.ink)
                        .monospacedDigit()
                }
                .padding(.vertical, 9)
            }
        }
        .padding(18)
        .glassCard(corner: 24)
    }

    private var budgetCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ToneBadge(symbol: "target", color: Theme.violet,
                          soft: Theme.violetSoft, size: 34)

                VStack(alignment: .leading, spacing: 3) {
                    Text("\(DateKey.monthShort(store.selectedMonth))总预算")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.ink)
                    Text("点右侧数字直接改")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }

                Spacer()

                Button {
                    Haptics.tap()
                    budgetField = store.totalBudget.map { Money.plain($0) } ?? ""
                    editingBudget = true
                } label: {
                    HStack(spacing: 4) {
                        Text("¥").font(.system(size: 11)).foregroundStyle(Theme.muted)
                        Text(store.totalBudget.map { Money.text($0) } ?? "未设置")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background {
                        Capsule().fill(Color.white.opacity(0.6))
                    }
                    .overlay {
                        Capsule().strokeBorder(Color.white.opacity(0.85), lineWidth: 1)
                    }
                }
                .buttonStyle(SpringButtonStyle(scale: 0.94))
            }

            if let total = store.totalBudget, total > 0 {
                Rectangle()
                    .fill(Theme.hairline)
                    .frame(height: 1)

                HStack {
                    Text("已用 \(Money.text(store.monthExpense)) · 剩 \(Money.text(store.budgetRemaining))")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                    Spacer()
                    LiquidBar(
                        progress: store.budgetProgress,
                        tint: LinearGradient(
                            colors: [Color(hex: "#37CBBB"), Color(hex: "#1D9E92")],
                            startPoint: .leading, endPoint: .trailing),
                        height: 6
                    )
                    .frame(width: 120)
                }
            }
        }
        .padding(18)
        .glassCard(corner: 24)
    }

    private var categoriesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("分类管理")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Button {
                    Haptics.tap()
                    showingNewCategory = true
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "plus").font(.system(size: 9, weight: .bold))
                        Text("新建").font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(Theme.tealDeep)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
                      spacing: 8) {
                ForEach(store.categories) { item in
                    HStack(spacing: 6) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(item.color)
                        Text(item.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.sub)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .background {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color.white.opacity(0.48))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.6), lineWidth: 1)
                    }
                }
            }
        }
        .padding(18)
        .glassCard(corner: 24)
    }

    private var dataCard: some View {
        VStack(spacing: 0) {
            if let url = exportURL {
                ShareLink(item: url) {
                    dataRow(symbol: "square.and.arrow.up", title: "分享导出的 CSV",
                            tint: Theme.sky, trailing: "已生成")
                }
            } else {
                Button {
                    Haptics.tap()
                    withAnimation(Motion.fade) { exportURL = store.exportCSV() }
                } label: {
                    dataRow(symbol: "square.and.arrow.up", title: "导出账目 CSV",
                            tint: Theme.sky, trailing: nil)
                }
            }

            Rectangle().fill(Theme.hairline).frame(height: 1)

            dataRow(symbol: "internaldrive", title: "本地存储",
                    tint: Theme.muted, trailing: "ledger.json")

            Rectangle().fill(Theme.hairline).frame(height: 1)

            dataRow(symbol: "lock.shield", title: "隐私",
                    tint: Theme.tealDeep, trailing: "不上传")
        }
        .padding(18)
        .glassCard(corner: 24)
    }

    private func dataRow(symbol: String, title: String,
                         tint: Color, trailing: String?) -> some View {
        HStack(spacing: 12) {
            ToneBadge(symbol: symbol, color: tint,
                      soft: tint.opacity(0.14), size: 34)
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.ink)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }
}
