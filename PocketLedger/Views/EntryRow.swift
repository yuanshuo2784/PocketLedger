import SwiftUI

struct EntryRow: View {
    @EnvironmentObject private var store: LedgerStore
    var entry: Entry

    init(entry: Entry) {
        self.entry = entry
    }

    private var category: CategoryItem? { store.category(entry.categoryID) }
    private var accountName: String { store.account(entry.accountID)?.name ?? "未指定" }

    var body: some View {
        HStack(spacing: 12) {
            CategoryBadge(symbol: category?.symbol ?? "questionmark",
                          color: category?.color ?? Theme.transfer,
                          size: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(category?.name ?? entry.kind.title)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(.white)
                Text(entry.note.isEmpty ? accountName : "\(entry.note) · \(accountName)")
                    .font(.caption2)
                    .foregroundStyle(Theme.tertiaryText)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(Money.signed(entry.amount, kind: entry.kind))
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(entry.kind.tint)
                Text(entry.date.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(Theme.tertiaryText)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}
