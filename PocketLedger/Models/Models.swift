import Foundation
import SwiftUI

// MARK: - 流水类型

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
        case .expense: return "arrow.up"
        case .income: return "arrow.down"
        case .transfer: return "arrow.left.arrow.right"
        }
    }

    var tint: Color {
        switch self {
        case .expense: return Theme.coralDeep
        case .income: return Theme.tealDeep
        case .transfer: return Theme.sky
        }
    }
}

// MARK: - 分类

struct CategoryItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String
    var toneRaw: String
    var kind: EntryKind

    var tone: Tone { Tone(rawValue: toneRaw) ?? .amber }
    var color: Color { tone.color }
    var softColor: Color { tone.softColor }
}

/// 语义色板：避免直接存 Color（Color 不可 Codable）
enum Tone: String, Codable, CaseIterable {
    case amber, sky, violet, teal, coral, mint, gold

    var color: Color {
        switch self {
        case .amber: return Color(hex: "#D99114")
        case .sky: return Color(hex: "#4C9BE8")
        case .violet: return Color(hex: "#8C7BF0")
        case .teal: return Color(hex: "#2BB3A3")
        case .coral: return Color(hex: "#F2603C")
        case .mint: return Color(hex: "#38A8C9")
        case .gold: return Color(hex: "#C79A2E")
        }
    }

    var softColor: Color {
        switch self {
        case .amber: return Color(hex: "#FDF2DF")
        case .sky: return Color(hex: "#E8F2FD")
        case .violet: return Color(hex: "#EFECFD")
        case .teal: return Color(hex: "#E2F5F3")
        case .coral: return Color(hex: "#FFEDE8")
        case .mint: return Color(hex: "#E4F4F8")
        case .gold: return Color(hex: "#FBF3E0")
        }
    }
}

// MARK: - 账户

struct Account: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String
    var toneRaw: String
    var openingBalance: Int
    var isCredit: Bool = false

    var tone: Tone { Tone(rawValue: toneRaw) ?? .sky }
    var color: Color { tone.color }
    var softColor: Color { tone.softColor }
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

    var expense: Int {
        items.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }
}

// MARK: - 金额（内部一律用「分」存整数）

enum Money {
    private static let group: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.maximumFractionDigits = 0
        f.usesGroupingSeparator = true
        return f
    }()

    /// 分 → 展示文本。整数不带小数，有分才显示两位。
    static func text(_ cents: Int) -> String {
        let negative = cents < 0
        let value = abs(cents)
        let yuan = value / 100
        let fen = value % 100
        let head = group.string(from: NSNumber(value: yuan)) ?? String(yuan)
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

    /// 编辑输入用：纯数字，两位小数
    static func plain(_ cents: Int) -> String {
        let yuan = Double(cents) / 100
        return String(format: "%.2f", yuan)
    }

    /// 输入文本 → 分
    static func cents(from text: String) -> Int? {
        let cleaned = text
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "¥", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, let value = Double(cleaned), value > 0 else { return nil }
        return Int((value * 100).rounded())
    }
}

// MARK: - 日期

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

    static func monthShort(_ date: Date) -> String {
        let c = calendar.dateComponents([.month], from: date)
        return "\(c.month ?? 0) 月"
    }

    static func yearLabel(_ date: Date) -> String {
        let c = calendar.dateComponents([.year], from: date)
        return "\(c.year ?? 0) 年"
    }

    static func weekOfYear(_ date: Date) -> Int {
        calendar.component(.weekOfYear, from: date)
    }

    static func startOfMonth(_ date: Date) -> Date {
        let c = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: c) ?? date
    }

    static func dayTitle(_ date: Date) -> String {
        if calendar.isDateInToday(date) { return "今天" }
        if calendar.isDateInYesterday(date) { return "昨天" }
        let c = calendar.dateComponents([.month, .day, .weekday], from: date)
        let names = ["日", "一", "二", "三", "四", "五", "六"]
        let index = (c.weekday ?? 1) - 1
        let w = (index >= 0 && index < names.count) ? names[index] : ""
        return "\(c.month ?? 0) 月 \(c.day ?? 0) 日 · 周\(w)"
    }
}
