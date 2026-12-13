import Foundation
import SwiftUI

// MARK: - 收支类型

enum EntryKind: String, Codable, CaseIterable, Identifiable {
    case expense
    case income
    case transfer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .expense: return "支出"
        case .income: return "收入"
        case .transfer: return "转账"
        }
    }

    var symbol: String {
        switch self {
        case .expense: return "arrow.up.right"
        case .income: return "arrow.down.left"
        case .transfer: return "arrow.left.arrow.right"
        }
    }

    var tint: Color {
        switch self {
        case .expense: return Theme.expense
        case .income: return Theme.income
        case .transfer: return Theme.transfer
        }
    }
}

// MARK: - 分类

struct CategoryItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String
    var colorHex: String
    var kind: EntryKind

    var color: Color { Color(hex: colorHex) }
}

// MARK: - 账户

struct Account: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String
    var colorHex: String
    var openingBalance: Int
    var isCredit: Bool = false

    var color: Color { Color(hex: colorHex) }
}

// MARK: - 一笔账

struct Entry: Identifiable, Codable, Hashable {
    var id = UUID()
    var kind: EntryKind
    var amount: Int
    var categoryID: UUID?
    var accountID: UUID
    var toAccountID: UUID?
    var note: String = ""
    var date: Date = Date()
}

// MARK: - 预算

struct Budget: Identifiable, Codable, Hashable {
    var id = UUID()
    var categoryID: UUID?
    var amount: Int
    var monthKey: String
    var isTotal: Bool { categoryID == nil }
}

// MARK: - 按日分组

struct DayGroup: Identifiable {
    let day: Date
    let items: [Entry]
    var id: Date { day }

    var net: Int {
        items.reduce(0) { sum, entry in
            switch entry.kind {
            case .expense: return sum - entry.amount
            case .income: return sum + entry.amount
            case .transfer: return sum
            }
        }
    }
}

// MARK: - 金额工具（内部一律用「分」存整数，杜绝浮点误差）

enum Money {
    private static let decimal: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.maximumFractionDigits = 0
        return f
    }()

    static func text(_ cents: Int) -> String {
        let negative = cents < 0
        let value = abs(cents)
        let yuan = value / 100
        let fen = value % 100
        let head = decimal.string(from: NSNumber(value: yuan)) ?? String(yuan)
        let body = fen == 0 ? head : String(format: "%@.%02d", head, fen)
        return negative ? "-" + body : body
    }

    static func signed(_ cents: Int, kind: EntryKind) -> String {
        switch kind {
        case .expense: return "-" + text(abs(cents))
        case .income: return "+" + text(abs(cents))
        case .transfer: return text(abs(cents))
        }
    }

    static func plain(_ cents: Int) -> String {
        let yuan = Double(cents) / 100.0
        return String(format: "%.2f", yuan)
    }
}

// MARK: - 日期工具

enum DateKey {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "zh_CN")
        c.firstWeekday = 2
        return c
    }()

    static func monthKey(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", c.year ?? 0, c.month ?? 0)
    }

    static func monthTitle(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month], from: date)
        return "\(c.year ?? 0) 年 \(c.month ?? 0) 月"
    }

    static func startOfMonth(_ date: Date) -> Date {
        let c = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: c) ?? date
    }

    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    static func dayTitle(_ date: Date) -> String {
        if calendar.isDateInToday(date) { return "今天" }
        if calendar.isDateInYesterday(date) { return "昨天" }
        let c = calendar.dateComponents([.month, .day, .weekday], from: date)
        let week = ["日", "一", "二", "三", "四", "五", "六"]
        let index = (c.weekday ?? 1) - 1
        let w = (index >= 0 && index < week.count) ? week[index] : ""
        return "\(c.month ?? 0) 月 \(c.day ?? 0) 日 · 周" + w
    }
}
