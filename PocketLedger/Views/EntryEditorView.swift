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

    private var isNew: Bool { entry == nil }

    private var filteredCategories: [CategoryItem] {
        store.categories.filter { $0.kind == kind }
    }

    private var amountCents: Int? {
        let cleaned = amountText.replacingOccurrences(of: ",", with: "")
        guard let value = Double(cleaned), value > 0 else { return nil }
        return Int((value * 100).rounded())
    }

    private var canSave: Bool {
        guard amountCents != nil, accountID != nil else { return false }
        if kind == .transfer { return toAccountID != nil && toAccountID != accountID }
        return categoryID != nil
    }

    var body: some View {
        ZStack {
            AmbientBackground()

            ScrollView {
                VStack(spacing: 16) {
                    kindPicker
                    amountPad
                    categoryPicker
                    accountPicker
                    noteField
                    dateRow
                    saveButton
                    Color.clear.frame(height: 20)
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
            }
            .scrollIndicators(.hidden)

            VStack {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .liquidGlass(Circle(), intensity: 0.6)
                    }
                    Spacer()
                    Text(isNew ? "记一笔" : "编辑记录")
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Color.clear.frame(width: 32, height: 32)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                Spacer()
            }
        }
        .onAppear(perform: setup)
    }

    private func setup() {
        if let entry = entry {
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
        }
    }

    // MARK: - 类型

    private var kindPicker: some View {
        HStack(spacing: 8) {
            ForEach(EntryKind.allCases) { item in
                Button {
                    SoftHaptics.tap()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        kind = item
                        categoryID = store.categories.first { $0.kind == item }?.id
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: item.symbol).font(.system(size: 11, weight: .bold))
                        Text(item.title).font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(kind == item ? .white : Theme.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(kind == item ? item.tint.opacity(0.32) : Color.white.opacity(0.05))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(kind == item ? item.tint.opacity(0.7) : Color.white.opacity(0.08),
                                          lineWidth: 1)
                    }
                }
            }
        }
    }

    // MARK: - 金额

    private var amountPad: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("¥")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.secondaryText)
                TextField("0.00", text: $amountText)
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            .padding(.vertical, 20)
            .padding(.horizontal, 18)
            .liquidGlassCard()
        }
    }

    // MARK: - 分类

    private var categoryPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("分类").font(.caption2).foregroundStyle(Theme.tertiaryText)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(filteredCategories) { item in
                    Button {
                        SoftHaptics.tap()
                        categoryID = item.id
                    } label: {
                        VStack(spacing: 6) {
                            CategoryBadge(symbol: item.symbol, color: item.color, size: 40)
                            Text(item.name)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(categoryID == item.id ? .white : Theme.secondaryText)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(categoryID == item.id ? item.color.opacity(0.20) : Color.white.opacity(0.04))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(categoryID == item.id ? item.color.opacity(0.6) : Color.clear,
                                              lineWidth: 1)
                        }
                    }
                }
            }
        }
    }

    // MARK: - 账户

    private var accountPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(kind == .transfer ? "从账户 / 到账户" : "账户")
                .font(.caption2).foregroundStyle(Theme.tertiaryText)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.accounts) { account in
                        let selected = accountID == account.id
                        Button {
                            SoftHaptics.tap()
                            accountID = account.id
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: account.symbol).font(.system(size: 11, weight: .semibold))
                                Text(account.name).font(.system(size: 12, weight: .medium))
                            }
                            .foregroundStyle(selected ? .white : Theme.secondaryText)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background {
                                Capsule().fill(selected ? account.color.opacity(0.30) : Color.white.opacity(0.05))
                            }
                            .overlay {
                                Capsule().strokeBorder(selected ? account.color.opacity(0.7)
                                                                : Color.white.opacity(0.08), lineWidth: 1)
                            }
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            if kind == .transfer {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.accounts.filter { $0.id != accountID }) { account in
                            let selected = toAccountID == account.id
                            Button {
                                SoftHaptics.tap()
                                toAccountID = account.id
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.right").font(.system(size: 10, weight: .bold))
                                    Text(account.name).font(.system(size: 12, weight: .medium))
                                }
                                .foregroundStyle(selected ? .white : Theme.secondaryText)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background {
                                    Capsule().fill(selected ? Theme.transfer.opacity(0.3) : Color.white.opacity(0.05))
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 备注与日期

    private var noteField: some View {
        HStack(spacing: 10) {
            Image(systemName: "text.alignleft").foregroundStyle(Theme.tertiaryText).font(.system(size: 13))
            TextField("", text: $note, prompt: Text("备注（可选）").foregroundStyle(Theme.tertiaryText))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .liquidGlass(RoundedRectangle(cornerRadius: 16, style: .continuous), intensity: 0.7)
    }

    private var dateRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "calendar").foregroundStyle(Theme.tertiaryText).font(.system(size: 13))
            DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                .labelsHidden()
                .colorScheme(.dark)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .liquidGlass(RoundedRectangle(cornerRadius: 16, style: .continuous), intensity: 0.7)
    }

    // MARK: - 保存

    private var saveButton: some View {
        Button {
            guard let cents = amountCents, let account = accountID else { return }
            var result = entry ?? Entry(kind: kind, amount: cents, categoryID: categoryID, accountID: account)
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
            SoftHaptics.success()
            dismiss()
        } label: {
            Text(isNew ? "保存" : "更新")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(LinearGradient(
                            colors: canSave ? [Theme.accent, Theme.transfer]
                                            : [Color.white.opacity(0.12), Color.white.opacity(0.08)],
                            startPoint: .leading,
                            endPoint: .trailing))
                }
                .opacity(canSave ? 1 : 0.6)
        }
        .disabled(!canSave)
    }
}
