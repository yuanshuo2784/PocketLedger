import Foundation
import Combine
import SwiftUI

@MainActor
final class LedgerStore: ObservableObject {
    @Published private(set) var entries: [Entry] = []
    @Published private(set) var categories: [CategoryItem] = []
    @Published private(set) var accounts: [Account] = []
    @Published private(set) var budgets: [Budget] = []
    @Published var selectedMonth: Date = DateKey.startOfMonth(Date())

    private let fileURL: URL
    private let seedKey = "PocketLedger.seed.v2"

    // MARK: - 生命周期

    init() {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.temporaryDirectory
        let dir = base.appendingPathComponent("PocketLedger", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("ledger.json")
        load()
        if entries.isEmpty && categories.isEmpty { seed() }
    }

    // MARK: - 派生数据

    var monthKey: String { DateKey.monthKey(selectedMonth) }

    var monthEntries: [Entry] {
        entries.filter { DateKey.monthKey($0.date) == monthKey }
    }

    var todaySpent: Int {
        entries
            .filter { $0.kind == .expense && DateKey.calendar.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.amount }
    }

    var monthExpense: Int {
        monthEntries.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    var monthIncome: Int {
        monthEntries.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }

    var monthBalance: Int { monthIncome - monthExpense }

    /// 与上月比的变化率（上月为 0 时返回 nil）
    var balanceChangeRatio: Double? {
        let cal = DateKey.calendar
        guard let prev = cal.date(byAdding: .month, value: -1, to: selectedMonth) else { return nil }
        let prevKey = DateKey.monthKey(prev)
        let prevIncome = entries.filter { $0.kind == .income && DateKey.monthKey($0.date) == prevKey }
            .reduce(0) { $0 + $1.amount }
        let prevExpense = entries.filter { $0.kind == .expense && DateKey.monthKey($0.date) == prevKey }
            .reduce(0) { $0 + $1.amount }
        let prevBalance = prevIncome - prevExpense
        guard prevBalance != 0 else { return nil }
        return Double(monthBalance - prevBalance) / Double(abs(prevBalance))
    }

    func category(_ id: UUID?) -> CategoryItem? {
        guard let id else { return nil }
        return categories.first { $0.id == id }
    }

    func account(_ id: UUID?) -> Account? {
        guard let id else { return nil }
        return accounts.first { $0.id == id }
    }

    func balance(of account: Account) -> Int {
        var value = account.openingBalance
        for entry in entries {
            switch entry.kind {
            case .income where entry.accountID == account.id:
                value += entry.amount
            case .expense where entry.accountID == account.id:
                value -= entry.amount
            case .transfer:
                if entry.accountID == account.id { value -= entry.amount }
                if entry.toAccountID == account.id { value += entry.amount }
            default:
                break
            }
        }
        return value
    }

    var netWorth: Int {
        accounts.reduce(0) { $0 + balance(of: $1) }
    }

    var expenseByCategory: [(category: CategoryItem, total: Int)] {
        var bucket: [UUID: Int] = [:]
        for entry in monthEntries where entry.kind == .expense {
            guard let cid = entry.categoryID else { continue }
            bucket[cid, default: 0] += entry.amount
        }
        return bucket.compactMap { key, value in
            guard let item = categories.first(where: { $0.id == key }) else { return nil }
            return (item, value)
        }
        .sorted { $0.total > $1.total }
    }

    var groupedEntries: [DayGroup] {
        group(monthEntries)
    }

    func groupedEntries(matching keyword: String) -> [DayGroup] {
        let key = keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return groupedEntries }
        let filtered = monthEntries.filter { entry in
            let name = category(entry.categoryID)?.name.lowercased() ?? ""
            let accountName = account(entry.accountID)?.name.lowercased() ?? ""
            return entry.note.lowercased().contains(key)
                || name.contains(key)
                || accountName.contains(key)
        }
        return group(filtered)
    }

    private func group(_ source: [Entry]) -> [DayGroup] {
        let cal = DateKey.calendar
        let dict = Dictionary(grouping: source) { cal.startOfDay(for: $0.date) }
        return dict
            .map { DayGroup(day: $0.key, items: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.day > $1.day }
    }

    // MARK: - 预算

    func budget(for categoryID: UUID?) -> Budget? {
        budgets.first { $0.monthKey == monthKey && $0.categoryID == categoryID }
    }

    var totalBudget: Int? {
        budget(for: nil)?.amount
    }

    var budgetProgress: Double {
        guard let total = totalBudget, total > 0 else { return 0 }
        return Double(monthExpense) / Double(total)
    }

    var budgetRemaining: Int {
        guard let total = totalBudget else { return 0 }
        return max(0, total - monthExpense)
    }

    func setBudget(_ amount: Int, categoryID: UUID? = nil) {
        if let index = budgets.firstIndex(where: {
            $0.monthKey == monthKey && $0.categoryID == categoryID
        }) {
            budgets[index].amount = amount
        } else {
            budgets.append(Budget(categoryID: categoryID, amount: amount, monthKey: monthKey))
        }
        persist()
    }

    // MARK: - 写入

    func addEntry(_ entry: Entry) {
        entries.append(entry)
        persist()
    }

    func updateEntry(_ entry: Entry) {
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index] = entry
        } else {
            entries.append(entry)
        }
        persist()
    }

    func deleteEntry(_ entry: Entry) {
        entries.removeAll { $0.id == entry.id }
        persist()
    }

    func addCategory(_ item: CategoryItem) {
        categories.append(item)
        persist()
    }

    func shiftMonth(_ delta: Int) {
        guard let next = DateKey.calendar.date(byAdding: .month, value: delta, to: selectedMonth)
        else { return }
        selectedMonth = DateKey.startOfMonth(next)
    }

    // MARK: - 导出

    func exportCSV() -> URL? {
        var lines = ["日期,类型,金额,分类,账户,备注"]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        for entry in entries.sorted(by: { $0.date > $1.date }) {
            let categoryName = category(entry.categoryID)?.name ?? "-"
            let accountName = account(entry.accountID)?.name ?? "-"
            let note = entry.note.replacingOccurrences(of: ",", with: "，")
            lines.append([
                formatter.string(from: entry.date),
                entry.kind.title,
                Money.plain(entry.amount),
                categoryName,
                accountName,
                note
            ].joined(separator: ","))
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("PocketLedger-\(monthKey).csv")
        do {
            try lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    // MARK: - 持久化

    private struct Snapshot: Codable {
        var entries: [Entry]
        var categories: [CategoryItem]
        var accounts: [Account]
        var budgets: [Budget]
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let snapshot = try? decoder.decode(Snapshot.self, from: data) else { return }
        entries = snapshot.entries
        categories = snapshot.categories
        accounts = snapshot.accounts
        budgets = snapshot.budgets
    }

    private func persist() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted]
        let snapshot = Snapshot(entries: entries, categories: categories,
                                accounts: accounts, budgets: budgets)
        guard let data = try? encoder.encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private func seed() {
        categories = [
            CategoryItem(name: "餐饮", symbol: "fork.knife", toneRaw: Tone.amber.rawValue, kind: .expense),
            CategoryItem(name: "交通", symbol: "car.fill", toneRaw: Tone.sky.rawValue, kind: .expense),
            CategoryItem(name: "购物", symbol: "bag.fill", toneRaw: Tone.violet.rawValue, kind: .expense),
            CategoryItem(name: "居住", symbol: "house.fill", toneRaw: Tone.teal.rawValue, kind: .expense),
            CategoryItem(name: "娱乐", symbol: "gamecontroller.fill", toneRaw: Tone.coral.rawValue, kind: .expense),
            CategoryItem(name: "医疗", symbol: "cross.case.fill", toneRaw: Tone.mint.rawValue, kind: .expense),
            CategoryItem(name: "学习", symbol: "book.fill", toneRaw: Tone.gold.rawValue, kind: .expense),
            CategoryItem(name: "工资", symbol: "banknote.fill", toneRaw: Tone.teal.rawValue, kind: .income),
            CategoryItem(name: "理财", symbol: "chart.line.uptrend.xyaxis", toneRaw: Tone.violet.rawValue, kind: .income)
        ]

        accounts = [
            Account(name: "现金", symbol: "banknote", toneRaw: Tone.teal.rawValue, openingBalance: 0),
            Account(name: "储蓄卡", symbol: "creditcard", toneRaw: Tone.sky.rawValue, openingBalance: 0),
            Account(name: "信用卡", symbol: "creditcard.fill", toneRaw: Tone.amber.rawValue,
                    openingBalance: 0, isCredit: true)
        ]

        let now = Date()
        let cal = DateKey.calendar
        let food = categories[0].id
        let car = categories[1].id
        let bag = categories[2].id
        let salary = categories[7].id
        let saving = accounts[1].id
        let cash = accounts[0].id
        let credit = accounts[2].id

        entries = [
            Entry(kind: .expense, amount: 3800, categoryID: food, accountID: saving,
                  note: "午饭", date: cal.date(byAdding: .hour, value: -2, to: now) ?? now),
            Entry(kind: .expense, amount: 1200, categoryID: car, accountID: cash,
                  note: "地铁", date: cal.date(byAdding: .hour, value: -5, to: now) ?? now),
            Entry(kind: .expense, amount: 24900, categoryID: bag, accountID: credit,
                  note: "键盘垫", date: cal.date(byAdding: .day, value: -1, to: now) ?? now),
            Entry(kind: .income, amount: 1_500_000, categoryID: salary, accountID: saving,
                  note: "月薪", date: cal.date(byAdding: .day, value: -3, to: now) ?? now)
        ]

        budgets = [Budget(categoryID: nil, amount: 600_000, monthKey: DateKey.monthKey(now))]
        persist()
    }
}
