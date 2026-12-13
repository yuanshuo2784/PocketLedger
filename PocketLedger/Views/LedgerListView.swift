import SwiftUI

struct LedgerListView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var search = ""
    @State private var editing: Entry?
    @State private var pendingDelete: Entry?
    @State private var ringProgress: Double = 0

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12, pinnedViews: [.sectionHeaders]) {
                headerBlock
                summaryCard
                donutCard
                searchBar

                ForEach(store.groupedEntries(matching: search)) { group in
                    Section {
                        VStack(spacing: 0) {
                            ForEach(Array(group.items.enumerated()), id: \.element.id) { index, entry in
                                EntryRow(entry: entry)
                                    .onTapGesture { editing = entry }
                                    .contextMenu {
                                        Button {
                                            editing = entry
                                        } label: {
                                            Label("编辑", systemImage: "pencil")
                                        }
                                        Button(role: .destructive) {
                                            pendingDelete = entry
                                        } label: {
                                            Label("删除", systemImage: "trash")
                                        }
                                    }
                                if index != group.items.count - 1 {
                                    Rectangle()
                                        .fill(Theme.hairline)
                                        .frame(height: 1)
                                        .padding(.leading, 58)
                                }
                            }
                        }
                        .glassCard(corner: 20)
                        .padding(.horizontal, 18)
                    } header: {
                        dayHeader(group)
                    }
                }

                Color.clear.frame(height: 24)
            }
        }
        .scrollIndicators(.hidden)
        .sheet(item: $editing) { entry in
            EntryEditorView(entry: entry, presetKind: entry.kind)
        }
        .alert("删除这笔记录？", isPresented: Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )) {
            Button("删除", role: .destructive) {
                if let entry = pendingDelete { store.deleteEntry(entry) }
                pendingDelete = nil
            }
            Button("取消", role: .cancel) { pendingDelete = nil }
        }
        .onAppear {
            withAnimation(Motion.soft.delay(0.1)) { ringProgress = 1 }
        }
    }

    // MARK: - 头部

    private var headerBlock: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text("明细")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("\(DateKey.monthShort(store.selectedMonth)) · 共 \(store.monthEntries.count) 笔")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 4)
    }

    // MARK: - 三格摘要

    private var summaryCard: some View {
        HStack(spacing: 0) {
            summaryCell(title: "收入", value: store.monthIncome, color: Theme.tealDeep)
            Rectangle().fill(Theme.hairline).frame(width: 1, height: 30)
            summaryCell(title: "支出", value: store.monthExpense, color: Theme.coralDeep)
            Rectangle().fill(Theme.hairline).frame(width: 1, height: 30)
            summaryCell(title: "结余", value: store.monthBalance, color: Theme.ink)
        }
        .padding(.vertical, 16)
        .glassCard(corner: 20)
        .padding(.horizontal, 18)
    }

    private func summaryCell(title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
            RollingNumber(value: value,
                          font: .system(size: 16, weight: .bold, design: .rounded),
                          color: color)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 环形图

    private var donutCard: some View {
        let data = store.expenseByCategory
        let total = data.reduce(0) { $0 + $1.total }

        return Group {
            if data.isEmpty {
                EmptyView()
            } else {
                HStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .stroke(Color(hex: "#16211D").opacity(0.055), lineWidth: 18)
                        ForEach(Array(data.enumerated()), id: \.element.category.id) { index, item in
                            Circle()
                                .trim(from: startAt(data, index) * ringProgress,
                                      to: (startAt(data, index) + share(item.total, total)) * ringProgress)
                                .stroke(item.category.color,
                                        style: StrokeStyle(lineWidth: 18, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .animation(Motion.soft.delay(Double(index) * 0.06),
                                           value: ringProgress)
                        }
                        VStack(spacing: 1) {
                            Text("总支出")
                                .font(.system(size: 10))
                                .foregroundStyle(Theme.muted)
                            RollingNumber(value: total,
                                          font: .system(size: 16, weight: .bold, design: .rounded))
                        }
                    }
                    .frame(width: 132, height: 132)

                    VStack(spacing: 9) {
                        ForEach(data.prefix(3), id: \.category.id) { item in
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(item.category.color)
                                    .frame(width: 8, height: 8)
                                Text(item.category.name)
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.sub)
                                Spacer(minLength: 4)
                                Text("\(Int((share(item.total, total) * 100).rounded()))%")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.ink)
                                    .monospacedDigit()
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(18)
                .glassCard(corner: 24)
                .padding(.horizontal, 18)
            }
        }
    }

    private func share(_ value: Int, _ total: Int) -> Double {
        total == 0 ? 0 : Double(value) / Double(total)
    }

    private func startAt(_ data: [(category: CategoryItem, total: Int)], _ index: Int) -> Double {
        let total = data.reduce(0) { $0 + $1.total }
        return data.prefix(index).reduce(0) { $0 + share($1.total, total) }
    }

    // MARK: - 搜索

    private var searchBar: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.muted)
            TextField("", text: $search,
                      prompt: Text("搜索备注或分类").foregroundStyle(Theme.muted))
                .font(.system(size: 13))
                .foregroundStyle(Theme.ink)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !search.isEmpty {
                Button {
                    withAnimation(Motion.fade) { search = "" }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.muted)
                }
            }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 12)
        .glassCard(corner: 16, tintOpacity: 0.45)
        .padding(.horizontal, 18)
    }

    // MARK: - 日期头

    private func dayHeader(_ group: DayGroup) -> some View {
        HStack {
            Text(DateKey.dayTitle(group.day))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.sub)
            Spacer()
            Text(Money.signed(abs(group.net), kind: group.net >= 0 ? .income : .expense))
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
                .monospacedDigit()
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 6)
        .background(Color.clear)
    }
}
