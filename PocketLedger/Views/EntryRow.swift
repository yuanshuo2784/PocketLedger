import SwiftUI

struct EntryRow: View {
    @EnvironmentObject private var store: LedgerStore
    var entry: Entry

    init(entry: Entry) {
        self.entry = entry
    }

    private var category: CategoryItem? { store.category(entry.categoryID) }
    private var accountName: String {
        store.account(entry.accountID)?.name ?? "未指定"
    }
    private var subtitle: String {
        entry.note.isEmpty ? accountName : "\(entry.note) · \(accountName)"
    }

    var body: some View {
        HStack(spacing: 12) {
            ToneBadge(symbol: category?.symbol ?? "questionmark",
                      color: category?.color ?? Theme.sky,
                      soft: category?.softColor ?? Theme.skySoft,
                      size: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(category?.name ?? entry.kind.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(Money.signed(entry.amount, kind: entry.kind))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(entry.kind.tint)
                    .monospacedDigit()
                Text(entry.date.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}
