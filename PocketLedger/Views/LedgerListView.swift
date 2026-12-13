import SwiftUI

struct LedgerListView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var search = ""
    @State private var editing: Entry?
    @State private var pendingDelete: Entry?

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                LazyVStack(spacing: 16, pinnedViews: [.sectionHeaders]) {
                    searchBar

                    if groups.isEmpty {
                        emptyState
                    } else {
                        ForEach(groups) { group in
                            Section {
                                VStack(spacing: 0) {
                                    ForEach(Array(group.items.enumerated()), id: \.element.id) { index, entry in
                                        EntryRow(entry: entry)
                                            .onTapGesture { editing = entry }
                                            .swipeActions(edge: .trailing) {
                                                Button(role: .destructive) {
                                                    pendingDelete = entry
                                                } label: {
                                                    Label("删除", systemImage: "trash")
                                                }
                                            }
                                        if index != group.items.count - 1 {
                                            Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 56)
                                        }
                                    }
                                }
                                .liquidGlass(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .padding(.horizontal, 18)
                            } header: {
                                dayHeader(group)
                            }
                        }
                    }

                    Color.clear.frame(height: 120)
                }
            }
            .scrollIndicators(.hidden)
        }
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
    }

    private var groups: [DayGroup] {
        store.groupedEntries(matching: search)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.tertiaryText)
            TextField("", text: $search, prompt: Text("搜索备注或分类").foregroundStyle(Theme.tertiaryText))
                .foregroundStyle(.white)
                .autocorrectionDisabled()
            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.tertiaryText)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .liquidGlass(RoundedRectangle(cornerRadius: 16, style: .continuous), intensity: 0.7)
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    private func dayHeader(_ group: DayGroup) -> some View {
        let total = group.net
        return HStack {
            Text(DateKey.dayTitle(group.day))
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            Spacer()
            Text(Money.signed(abs(total), kind: total >= 0 ? .income : .expense))
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(Theme.tertiaryText)
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 6)
        .background(Color.clear)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Theme.tertiaryText)
            Text("这个月还没有记录")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(Theme.secondaryText)
            Text("点下方 + 记第一笔")
                .font(.caption)
                .foregroundStyle(Theme.tertiaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
    }
}
