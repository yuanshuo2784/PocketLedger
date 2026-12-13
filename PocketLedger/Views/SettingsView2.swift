import SwiftUI

struct SettingsView2: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var exportURL: URL?
    @State private var budgetInput: String = ""
    @State private var editingBudget = false
    @State private var showingNewCategory = false
    @State private var newCategoryName = ""
    @State private var newCategoryKind: EntryKind = .expense

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                profileCard
                accountsCard
                budgetCard
                categoriesCard
                dataCard
                Color.clear.frame(height: 120)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
        .alert("设置本月总预算", isPresented: $editingBudget) {
            TextField("金额", text: $budgetInput).keyboardType(.decimalPad)
            Button("保存") {
                if let value = Double(budgetInput) {
                    store.setBudget(Int(value * 100), categoryID: nil)
                }
            }
            Button("取消", role: .cancel) {}
        }
        .alert("新建分类", isPresented: $showingNewCategory) {
            TextField("分类名", text: $newCategoryName)
            Button("创建") {
                let name = newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { return }
                store.addCategory(CategoryItem(name: name,
                                               symbol: newCategoryKind == .income ? "banknote.fill" : "tag.fill",
                                               colorHex: newCategoryKind == .income ? "#30D158" : "#FF9F0A",
                                               kind: newCategoryKind))
                newCategoryName = ""
            }
            Button("取消", role: .cancel) {}
        }
    }

    private var profileCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(
                        LinearGradient(colors: [Theme.accent, Theme.transfer],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    Text("账")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .frame(width: 54, height: 54)

                VStack(alignment: .leading, spacing: 3) {
                    Text("我的账本").font(.system(.headline, design: .rounded).weight(.semibold))
                        .foregroundStyle(.white)
                    Text("净资产 \(Money.text(store.netWorth)) · \(store.entries.count) 笔记录")
                        .font(.caption2)
                        .foregroundStyle(Theme.tertiaryText)
                }
                Spacer()
            }
        }
        .padding(18)
        .liquidGlassCard()
    }

    private var accountsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("账户余额").font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(.white)

            ForEach(store.accounts) { account in
                HStack(spacing: 12) {
                    CategoryBadge(symbol: account.symbol, color: account.color, size: 34)
                    Text(account.name)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(Money.text(store.balance(of: account)))
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(store.balance(of: account) < 0 ? Theme.expense : .white)
                }
            }
        }
        .padding(18)
        .liquidGlassCard()
    }

    private var budgetCard: some View {
        Button {
            budgetInput = store.totalBudget.map { Money.plain($0) } ?? ""
            editingBudget = true
        } label: {
            HStack(spacing: 12) {
                CategoryBadge(symbol: "target", color: Theme.accent, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("本月总预算").font(.system(.subheadline, design: .rounded)).foregroundStyle(.white)
                    Text(store.totalBudget.map { Money.text($0) } ?? "未设置")
                        .font(.caption2)
                        .foregroundStyle(Theme.tertiaryText)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.tertiaryText)
            }
            .padding(18)
            .liquidGlassCard()
        }
    }

    private var categoriesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("分类管理").font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    showingNewCategory = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus").font(.system(size: 10, weight: .bold))
                        Text("新建").font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(Theme.accent)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(store.categories) { item in
                    HStack(spacing: 6) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(item.color)
                        Text(item.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.secondaryText)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                    }
                }
            }
        }
        .padding(18)
        .liquidGlassCard()
    }

    private var dataCard: some View {
        VStack(spacing: 12) {
            if let url = exportURL {
                ShareLink(item: url) {
                    row(symbol: "square.and.arrow.up", title: "分享导出的 CSV", tint: Theme.transfer, trailing: "已生成")
                }
            } else {
                Button {
                    exportURL = store.exportCSV()
                } label: {
                    row(symbol: "square.and.arrow.up", title: "导出账目 CSV", tint: Theme.transfer, trailing: nil)
                }
            }

            Divider().overlay(Color.white.opacity(0.06))

            row(symbol: "internaldrive", title: "本地存储", tint: Theme.tertiaryText, trailing: "ledger.json")

            Divider().overlay(Color.white.opacity(0.06))

            row(symbol: "lock.shield", title: "隐私", tint: Theme.income, trailing: "不上传")
        }
        .padding(18)
        .liquidGlassCard()
    }

    private func row(symbol: String, title: String, tint: Color, trailing: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold))
                .foregroundStyle(tint).frame(width: 22)
            Text(title).font(.system(.subheadline, design: .rounded)).foregroundStyle(.white)
            Spacer()
            if let trailing = trailing {
                Text(trailing).font(.caption2).foregroundStyle(Theme.tertiaryText)
            }
        }
    }
}
