import SwiftUI

struct EntryEditorView: View {
    @EnvironmentObject private var store: LedgerStore
    @Environment(\.dismiss) private var dismiss

    var entry: Entry?
    var presetKind: EntryKind

    @State private var kind: EntryKind = .expense
    @State private var amountText: String = ""
    @State private var categoryID: UUID?
    @State private var accountID: UUID?
    @State private var toAccountID: UUID?
    @State private var note: String = ""
    @State private var date: Date = Date()
    @FocusState private var amountFocused: Bool

    private var isNew: Bool { entry == nil }
    private var amountCents: Int? { Money.cents(from: amountText) }
    private var filteredCategories: [CategoryItem] {
        store.categories.filter { $0.kind == kind }
    }
    private var canSave: Bool {
        guard amountCents != nil, accountID != nil else { return false }
        if kind == .transfer {
            return toAccountID != nil && toAccountID != accountID
        }
        return categoryID != nil
    }

    var body: some View {
        ZStack {
            AmbientBackdrop()
            content
        }
        .onAppear(perform: setup)
    }

    private var content: some View {
        VStack(spacing: 0) {
            navBar

            ScrollView {
                VStack(spacing: 14) {
                    kindPicker
                    amountField
                    categoryGrid
                    accountSection
                    noteField
                    dateField
                    saveButton
                    Color.clear.frame(height: 20)
                }
                .padding(.horizontal, 18)
                .padding(.top, 4)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var navBar: some View {
        HStack {
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.sub)
                    .frame(width: 32, height: 32)
                    .glassCard(corner: 16, tintOpacity: 0.45)
            }
            .buttonStyle(SpringButtonStyle())

            Spacer()

            Text(isNew ? "记一笔" : "编辑")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.ink)

            Spacer()

            Color.clear.frame(width: 32, height: 32)
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 14)
    }

    private var kindPicker: some View {
        HStack(spacing: 8) {
            ForEach(EntryKind.allCases) { item in
                let active = kind == item
                Button {
                    Haptics.tap()
                    withAnimation(Motion.jelly()) {
                        kind = item
                        categoryID = store.categories.first { $0.kind == item }?.id
                        if item == .transfer { toAccountID = nil }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: item.symbol).font(.system(size: 12, weight: .bold))
                        Text(item.title).font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(active ? .white : Theme.sub)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background {
                        if active {
                            Capsule().fill(
                                LinearGradient(
                                    colors: [Color(hex: "#FF8A70"), Color(hex: "#F2603C")],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                )
                            )
                        } else {
                            Capsule().fill(Color.white.opacity(0.55))
                        }
                    }
                    .overlay {
                        Capsule().strokeBorder(
                            active ? Color.white.opacity(0.4) : Color.white.opacity(0.7),
                            lineWidth: 1
                        )
                    }
                    .scaleEffect(active ? 1 : 0.98)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var amountField: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text("¥")
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.muted)
            TextField("0.00", text: $amountText)
                .font(.system(size: 46, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .focused($amountFocused)
                .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 18)
        .glassCard(corner: 24)
    }

    private var categoryGrid: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("分类")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.muted)
                .padding(.leading, 2)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4),
                      spacing: 10) {
                ForEach(filteredCategories) { item in
                    let active = categoryID == item.id
                    Button {
                        Haptics.tap()
                        withAnimation(Motion.jelly()) { categoryID = item.id }
                    } label: {
                        VStack(spacing: 7) {
                            ZStack {
                                Circle().fill(item.softColor.opacity(active ? 1 : 0.9))
                                Image(systemName: item.symbol)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(item.color)
                            }
                            .frame(width: 40, height: 40)

                            Text(item.name)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(active ? Theme.ink : Theme.sub)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background {
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(active ? item.softColor.opacity(0.95)
                                             : Color.white.opacity(0.5))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .strokeBorder(
                                    active ? item.color.opacity(0.5) : Color.white.opacity(0.62),
                                    lineWidth: 1
                                )
                        }
                        .scaleEffect(active ? 1.0 : 0.985)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(kind == .transfer ? "从账户 / 到账户" : "账户")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.muted)
                .padding(.leading, 2)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.accounts) { account in
                        accountChip(account: account,
                                    selected: accountID == account.id,
                                    tint: Theme.sky) {
                            accountID = account.id
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            if kind == .transfer {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.accounts.filter { $0.id != accountID }) { account in
                            accountChip(account: account,
                                        selected: toAccountID == account.id,
                                        tint: Theme.teal) {
                                toAccountID = account.id
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func accountChip(account: Account, selected: Bool,
                             tint: Color, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            withAnimation(Motion.jelly()) { action() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: account.symbol).font(.system(size: 11, weight: .semibold))
                Text(account.name).font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(selected ? .white : Theme.sub)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background {
                Capsule().fill(selected
                    ? AnyShapeStyle(LinearGradient(
                        colors: [Color(hex: "#60AFF0"), Color(hex: "#3C8CD7")],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
                    : AnyShapeStyle(Color.white.opacity(0.55)))
            }
            .overlay {
                Capsule().strokeBorder(
                    selected ? Color.white.opacity(0.4) : Color.white.opacity(0.7),
                    lineWidth: 1
                )
            }
        }
        .buttonStyle(.plain)
    }

    private var noteField: some View {
        HStack(spacing: 10) {
            Image(systemName: "text.alignleft")
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
            TextField("", text: $note,
                      prompt: Text("备注（可选）").foregroundStyle(Theme.muted))
                .font(.system(size: 14))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .glassCard(corner: 16, tintOpacity: 0.45)
    }

    private var dateField: some View {
        HStack(spacing: 10) {
            Image(systemName: "calendar")
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
            DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                .labelsHidden()
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassCard(corner: 16, tintOpacity: 0.45)
    }

    private var saveButton: some View {
        Button {
            guard let cents = amountCents, let account = accountID else { return }
            var result = entry ?? Entry(kind: kind, amount: cents,
                                        categoryID: categoryID, accountID: account)
            result.kind = kind
            result.amount = cents
            result.categoryID = kind == .transfer ? nil : categoryID
            result.accountID = account
            result.toAccountID = kind == .transfer ? toAccountID : nil
            result.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            result.date = date

            if isNew {
                store.addEntry(result)
            } else {
                store.updateEntry(result)
            }
            Haptics.success()
            dismiss()
        } label: {
            Text(isNew ? "保存" : "更新")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background {
                    ZStack {
                        LinearGradient(
                            colors: canSave
                                ? [Color(hex: "#3ACFC0"), Color(hex: "#2E92D4")]
                                : [Color(hex: "#B8C4C0"), Color(hex: "#A2B0AB")],
                            startPoint: .leading, endPoint: .trailing
                        )
                        RadialGradient(colors: [Color.white.opacity(0.3), Color.clear],
                                       center: .topLeading,
                                       startRadius: 0, endRadius: 160)
                    }
                }
                .clipShape(Capsule())
                .overlay {
                    Capsule().strokeBorder(Color.white.opacity(0.4), lineWidth: 1)
                }
                .shadow(color: canSave ? Color(hex: "#2E92D4").opacity(0.34) : .clear,
                        radius: 14, y: 8)
        }
        .buttonStyle(SpringButtonStyle(scale: 0.98))
        .disabled(!canSave)
        .animation(Motion.soft, value: canSave)
    }

    private func setup() {
        if let entry {
            kind = entry.kind
            amountText = Money.plain(entry.amount)
            categoryID = entry.categoryID
            accountID = entry.accountID
            toAccountID = entry.toAccountID
            note = entry.note
            date = entry.date
        } else {
            kind = presetKind
            accountID = store.accounts.first?.id
            categoryID = store.categories.first { $0.kind == presetKind }?.id
            amountFocused = true
        }
    }
}
