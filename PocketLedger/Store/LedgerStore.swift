import Foundation
import Combine
import SwiftUI

final class LedgerStore: ObservableObject {
    @Published private(set) var entries: [Entry] = []
    @Published private(set) var categories: [CategoryItem] = []
    @Published private(set) var accounts: [Account] = []
    @Published private(set) var budgets: [Budget] = []
    @Published var selectedMonth: Date = DateKey.startOfMonth(Date())

    private let fileURL: URL
    private let seedKey = "PocketLedger.seed.v1"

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

    // MARK: - 查询

    var monthKey: String { DateKey.monthKey(selectedMonth) }

    var monthEntries: [Entry] {
        entries.filter { DateKey.monthKey($0.date) == monthKey }
    }

    var todaySpent: Int {
        let cal = DateKey.calendar
        return entries
            .filter { $0.kind == .expense && cal.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.amount }
    }

    var monthExpense: Int {
        monthEntries.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    var monthIncome: Int {
        monthEntries.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }

    var monthBalance: Int { monthIncome - monthExpense }

    /// 按日分组、组内按时间倒序
    var groupedEntries: [DayGroup] {
        let cal = DateKey.calendar
        let dict = Dictionary(grouping: monthEntries) { cal.startOfDay(for: $0.date) }
        return dict
            .map { DayGroup(day: $0.key, items: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.day > $1.day }
    }

    /// 过滤 + 分组（搜索用）
    func groupedEntries(matching keyword: String) -> [DayGroup] {
        let key = keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return groupedEntries }
        let cal = DateKey.calendar
        let filtered = monthEntries.filter { entry in
            let categoryName = category(entry.categoryID)?.name.lowercased() ?? ""
            return entry.note.lowercased().contains(key) || categoryName.contains(key)
        }
        let dict = Dictionary(grouping: filtered) { cal.startOfDay(for: $0.date) }
        return dict
            .map { DayGroup(day: $0.key, items: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.day > $1.day }
    }

    func category(_ id: UUID?) -> CategoryItem? {
        guard let id = id else { return nil }
        return categories.first { $0.id == id }
    }

    func account(_ id: UUID?) -> Account? {
        guard let id = id else { return nil }
        return accounts.first { $0.id == id }
    }

    /// 账户余额 = 期初 + 收入 - 支出（转账两边抵消）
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

    /// 分类聚合（仅支出）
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

    func budget(for categoryID: UUID?) -> Budget? {
        budgets.first { $0.monthKey == monthKey && $0.categoryID == categoryID }
    }

    var totalBudget: Int? { budget(for: nil)?.amount }

    func spent(for categoryID: UUID) -> Int {
        monthEntries
            .filter { $0.kind == .expense && $0.categoryID == categoryID }
            .reduce(0) { $0 + $1.amount }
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

    func addAccount(_ item: Account) {
        accounts.append(item)
        persist()
    }

    func setBudget(_ amount: Int, categoryID: UUID?) {
        if let index = budgets.firstIndex(where: { $0.monthKey == monthKey && $0.categoryID == categoryID }) {
            budgets[index].amount = amount
        } else {
            budgets.append(Budget(categoryID: categoryID, amount: amount, monthKey: monthKey))
        }
        persist()
    }

    func shiftMonth(_ delta: Int) {
        let cal = DateKey.calendar
        if let next = cal.date(byAdding: .month, value: delta, to: selectedMonth) {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                selectedMonth = DateKey.startOfMonth(next)
            }
        }
    }

    // MARK: - 导出

    func exportCSV() -> URL? {
        var lines = ["日期,类型,金额,分类,账户,备注"]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        for entry in entries.sorted(by: { $0.date > $1.date }) {
            let category = category(entry.categoryID)?.name ?? "-"
            let accountName = account(entry.accountID)?.name ?? "-"
            let note = entry.note.replacingOccurrences(of: ",", with: "，")
            lines.append([
                formatter.string(from: entry.date),
                entry.kind.title,
                Money.plain(entry.amount),
                category,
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
            CategoryItem(name: "餐饮", symbol: "fork.knife", colorHex: "#FF9F0A", kind: .expense),
            CategoryItem(name: "交通", symbol: "car.fill", colorHex: "#0A84FF", kind: .expense),
            CategoryItem(name: "购物", symbol: "bag.fill", colorHex: "#BF5AF2", kind: .expense),
            CategoryItem(name: "居住", symbol: "house.fill", colorHex: "#32D74B", kind: .expense),
            CategoryItem(name: "娱乐", symbol: "gamecontroller.fill", colorHex: "#FF375F", kind: .expense),
            CategoryItem(name: "医疗", symbol: "cross.case.fill", colorHex: "#64D2FF", kind: .expense),
            CategoryItem(name: "学习", symbol: "book.fill", colorHex: "#FFD60A", kind: .expense),
            CategoryItem(name: "工资", symbol: "banknote.fill", colorHex: "#30D158", kind: .income),
            CategoryItem(name: "理财", symbol: "chart.line.uptrend.xyaxis", colorHex: "#5E5CE6", kind: .income)
        ]
        accounts = [
            Account(name: "现金", symbol: "banknote", colorHex: "#30D158", openingBalance: 0),
            Account(name: "储蓄卡", symbol: "creditcard", colorHex: "#0A84FF", openingBalance: 0),
            Account(name: "信用卡", symbol: "creditcard.fill", colorHex: "#FF9F0A",
                    openingBalance: 0, isCredit: true)
        ]

        let now = Date()
        let cal = DateKey.calendar
        let foodID = categories[0].id
        let trafficID = categories[1].id
        let shopID = categories[2].id
        let salaryID = categories[7].id

        entries = [
            Entry(kind: .expense, amount: 3800, categoryID: foodID,
                  accountID: accounts[1].id, note: "午饭",
                  date: cal.date(byAdding: .hour, value: -2, to: now) ?? now),
            Entry(kind: .expense, amount: 1200, categoryID: trafficID,
                  accountID: accounts[0].id, note: "地铁",
                  date: cal.date(byAdding: .hour, value: -5, to: now) ?? now),
            Entry(kind: .expense, amount: 24900, categoryID: shopID,
                  accountID: accounts[2].id, note: "键盘垫",
                  date: cal.date(byAdding: .day, value: -1, to: now) ?? now),
            Entry(kind: .income, amount: 1500000, categoryID: salaryID,
                  accountID: accounts[1].id, note: "月薪",
                  date: cal.date(byAdding: .day, value: -3, to: now) ?? now)
        ]
        budgets = [
            Budget(categoryID: nil, amount: 600000, monthKey: DateKey.monthKey(now)),
            Budget(categoryID: foodID, amount: 150000, monthKey: DateKey.monthKey(now))
        ]
        persist()
    }
}
