//
//  Badge.swift
//  UzaoCalculator
//
//  バッジ（実績）。44種類。条件は BadgeRules にまとめる。
//  rawValue は保存データに使うので変えないこと（旧バージョンの4種はそのまま）。
//

import Foundation

nonisolated enum BadgeGroup: String, CaseIterable, Sendable {
    case numbers = "数字ハンター"
    case habit = "計算の習慣"
    case estimate = "見積もり"
    case challenge = "ドリル・チャレンジ"
    case collection = "コレクション"
}

nonisolated enum BadgeType: String, CaseIterable, Codable, Sendable {
    // 数字ハンター
    case prime, soroban, physics, perfect, palindrome, powerOfTwo, fibonacci, square, cube
    case taxicab, kaprekar, amicable, negative, tiny, huge, zeroDivide, goroawase, history, landmark
    // 計算の習慣
    case clicker, calc10, calc100, calc1000, calc10000, nightOwl, earlyBird
    // 見積もり
    case firstEstimate, exactEstimate, streak5, streak20, estimate100, sharpEye
    // ドリル・チャレンジ
    case drillFirst, drillPerfect, drillHardPerfect, timeAttack10, dailyFirst, daily7, daily30
    // コレクション
    case skinChanger, poke50, level10, level30, dexHalf

    var group: BadgeGroup {
        switch self {
        case .prime, .soroban, .physics, .perfect, .palindrome, .powerOfTwo, .fibonacci, .square, .cube,
             .taxicab, .kaprekar, .amicable, .negative, .tiny, .huge, .zeroDivide, .goroawase, .history, .landmark:
            return .numbers
        case .clicker, .calc10, .calc100, .calc1000, .calc10000, .nightOwl, .earlyBird:
            return .habit
        case .firstEstimate, .exactEstimate, .streak5, .streak20, .estimate100, .sharpEye:
            return .estimate
        case .drillFirst, .drillPerfect, .drillHardPerfect, .timeAttack10, .dailyFirst, .daily7, .daily30:
            return .challenge
        case .skinChanger, .poke50, .level10, .level30, .dexHalf:
            return .collection
        }
    }

    var displayName: String {
        switch self {
        case .prime: return "素数マスター"
        case .soroban: return "ゾロ目コレクター"
        case .physics: return "物理定数ハンター"
        case .perfect: return "完全数の求道者"
        case .palindrome: return "回文マニア"
        case .powerOfTwo: return "2の累乗ビット職人"
        case .fibonacci: return "フィボナッチの弟子"
        case .square: return "平方数スクエア"
        case .cube: return "立方体ビルダー"
        case .taxicab: return "タクシー数"
        case .kaprekar: return "カプレカーの迷宮"
        case .amicable: return "友愛数の仲人"
        case .negative: return "マイナスの世界"
        case .tiny: return "ミクロの探検家"
        case .huge: return "天文学者"
        case .zeroDivide: return "無限への挑戦者"
        case .goroawase: return "語呂合わせ師"
        case .history: return "歴史の目撃者"
        case .landmark: return "高さマニア"
        case .clicker: return "連打の達人"
        case .calc10: return "はじめの10回"
        case .calc100: return "百計算"
        case .calc1000: return "千計算"
        case .calc10000: return "万計算"
        case .nightOwl: return "夜ふかし計算"
        case .earlyBird: return "早起き計算"
        case .firstEstimate: return "はじめての見積もり"
        case .exactEstimate: return "ぴったり賞"
        case .streak5: return "5連続合格"
        case .streak20: return "20連続合格"
        case .estimate100: return "見積もり100回"
        case .sharpEye: return "鋭い目"
        case .drillFirst: return "ドリル初挑戦"
        case .drillPerfect: return "ドリル満点"
        case .drillHardPerfect: return "上級ドリル満点"
        case .timeAttack10: return "60秒で10問"
        case .dailyFirst: return "今日の5問デビュー"
        case .daily7: return "7日連続"
        case .daily30: return "30日連続"
        case .skinChanger: return "衣替え"
        case .poke50: return "つつき魔"
        case .level10: return "レベル10"
        case .level30: return "レベル30"
        case .dexHalf: return "図鑑半分"
        }
    }

    /// 取り方のヒント（まだ取っていない時に見せる）
    var description: String {
        switch self {
        case .prime: return "計算結果が素数になる"
        case .soroban: return "計算結果がゾロ目になる"
        case .physics: return "物理定数（円周率、e、9.8など）を出す"
        case .perfect: return "完全数（6, 28, 496, 8128）を出す"
        case .palindrome: return "3桁以上の回文数を出す（例 12321）"
        case .powerOfTwo: return "16以上の2の累乗を出す"
        case .fibonacci: return "13以上のフィボナッチ数を出す"
        case .square: return "100以上の平方数を出す"
        case .cube: return "27以上の立方数を出す"
        case .taxicab: return "1729を出す"
        case .kaprekar: return "6174を出す"
        case .amicable: return "友愛数（220か284）を出す"
        case .negative: return "答えがマイナスになる"
        case .tiny: return "0.001より小さい答えを出す（0以外）"
        case .huge: return "1兆以上の答えを出す"
        case .zeroDivide: return "0で割ろうとする"
        case .goroawase: return "語呂合わせの数（4649など）を出す"
        case .history: return "有名な年号を出す"
        case .landmark: return "有名な山や塔の高さを出す"
        case .clicker: return "続けて100回計算する"
        case .calc10: return "累計10回計算する"
        case .calc100: return "累計100回計算する"
        case .calc1000: return "累計1000回計算する"
        case .calc10000: return "累計10000回計算する"
        case .nightOwl: return "深夜0時〜4時に計算する"
        case .earlyBird: return "朝5時〜7時に計算する"
        case .firstEstimate: return "はじめて見積もりをする"
        case .exactEstimate: return "見積もりをぴったり当てる"
        case .streak5: return "見積もりで5回連続合格"
        case .streak20: return "見積もりで20回連続合格"
        case .estimate100: return "見積もりを100回する"
        case .sharpEye: return "見積もりで50回合格"
        case .drillFirst: return "ドリルを1回やりきる"
        case .drillPerfect: return "ドリルで10問全部合格"
        case .drillHardPerfect: return "上級ドリルで10問全部合格"
        case .timeAttack10: return "60秒チャレンジで10問合格"
        case .dailyFirst: return "今日の5問をはじめて解く"
        case .daily7: return "今日の5問を7日連続で解く"
        case .daily30: return "今日の5問を30日連続で解く"
        case .skinChanger: return "着せ替えを変える"
        case .poke50: return "ウザオを50回つつく"
        case .level10: return "レベル10になる"
        case .level30: return "レベル30になる"
        case .dexHalf: return "セリフ図鑑を半分うめる"
        }
    }

    /// SF Symbols の名前
    var symbol: String {
        switch self {
        case .prime: return "number"
        case .soroban: return "sparkles"
        case .physics: return "atom"
        case .perfect: return "star.circle"
        case .palindrome: return "arrow.left.arrow.right"
        case .powerOfTwo: return "square.grid.2x2"
        case .fibonacci: return "leaf"
        case .square: return "square"
        case .cube: return "cube"
        case .taxicab: return "car"
        case .kaprekar: return "arrow.triangle.2.circlepath"
        case .amicable: return "heart.circle"
        case .negative: return "minus.circle"
        case .tiny: return "circle.dotted"
        case .huge: return "globe"
        case .zeroDivide: return "infinity"
        case .goroawase: return "text.bubble"
        case .history: return "building.columns"
        case .landmark: return "mountain.2"
        case .clicker: return "hand.tap"
        case .calc10: return "1.circle"
        case .calc100: return "flame"
        case .calc1000: return "bolt"
        case .calc10000: return "crown"
        case .nightOwl: return "moon.stars"
        case .earlyBird: return "sunrise"
        case .firstEstimate: return "eye"
        case .exactEstimate: return "target"
        case .streak5: return "chart.line.uptrend.xyaxis"
        case .streak20: return "scope"
        case .estimate100: return "pencil"
        case .sharpEye: return "binoculars"
        case .drillFirst: return "book"
        case .drillPerfect: return "medal"
        case .drillHardPerfect: return "trophy"
        case .timeAttack10: return "timer"
        case .dailyFirst: return "calendar"
        case .daily7: return "calendar.badge.clock"
        case .daily30: return "star"
        case .skinChanger: return "paintpalette"
        case .poke50: return "hand.point.up.left"
        case .level10: return "graduationcap"
        case .level30: return "sun.max"
        case .dexHalf: return "books.vertical"
        }
    }
}

nonisolated struct Badge: Identifiable, Codable, Sendable {
    let id: UUID
    let type: BadgeType
    var isUnlocked: Bool
    var unlockedAt: Date?
    var unlockedMessage: String

    init(id: UUID = UUID(), type: BadgeType, isUnlocked: Bool = false, unlockedAt: Date? = nil, unlockedMessage: String = "") {
        self.id = id
        self.type = type
        self.isUnlocked = isUnlocked
        self.unlockedAt = unlockedAt
        self.unlockedMessage = unlockedMessage
    }
}

/// バッジの条件
nonisolated enum BadgeRules {

    /// 計算結果の数から取れるバッジ（バッジと、取った時のひとこと）
    static func badges(forResult value: Double, text: String) -> [(BadgeType, String)] {
        var found: [(BadgeType, String)] = []
        let isInteger = value.rounded() == value && abs(value) <= 1e12
        let int: Int? = isInteger ? Int(value) : nil

        if let n = int, n >= 2, isPrime(n) {
            found.append((.prime, "\(n)は素数です。素晴らしい！"))
        }
        if isRepdigit(text) {
            found.append((.soroban, "ゾロ目発見！\(text)"))
        }
        if isPhysicsConstant(value) {
            found.append((.physics, "物理定数を発見しました！"))
        }
        if let n = int, [6, 28, 496, 8128].contains(n) {
            found.append((.perfect, "\(n)は完全数です。"))
        }
        if let n = int, n >= 100, isPalindrome(String(n)) {
            found.append((.palindrome, "\(n)は回文数です。"))
        }
        if let n = int, n >= 16, n & (n - 1) == 0 {
            found.append((.powerOfTwo, "\(n)は2の累乗です。"))
        }
        if let n = int, n >= 13, fibonacciNumbers.contains(n) {
            found.append((.fibonacci, "\(n)はフィボナッチ数です。"))
        }
        if let n = int, n >= 100, isPerfectPower(n, exponent: 2) {
            found.append((.square, "\(n)は平方数です。"))
        }
        if let n = int, n >= 27, isPerfectPower(n, exponent: 3) {
            found.append((.cube, "\(n)は立方数です。"))
        }
        if int == 1729 { found.append((.taxicab, "1729、タクシー数です。")) }
        if int == 6174 { found.append((.kaprekar, "6174、カプレカー定数です。")) }
        if int == 220 || int == 284 { found.append((.amicable, "友愛数を見つけました。")) }
        if value < 0 { found.append((.negative, "マイナスの答えを出しました。")) }
        if value != 0 && abs(value) < 0.001 { found.append((.tiny, "とても小さい数を出しました。")) }
        if abs(value) >= 1e12 { found.append((.huge, "1兆を超えました。")) }
        if let n = int, [39, 1122, 2525, 4649, 5963].contains(n) {
            found.append((.goroawase, "\(n)、語呂合わせですね。"))
        }
        if let n = int, [1185, 1192, 1600, 1603, 1868].contains(n) {
            found.append((.history, "\(n)年、歴史の年号です。"))
        }
        if let n = int, [333, 634, 3776, 8848].contains(n) {
            found.append((.landmark, "\(n)メートル、有名な高さです。"))
        }
        return found
    }

    static func isPrime(_ n: Int) -> Bool {
        guard n >= 2 else { return false }
        guard n != 2 else { return true }
        guard n % 2 != 0 else { return false }
        var i = 3
        while i * i <= n {
            if n % i == 0 { return false }
            i += 2
        }
        return true
    }

    static func isRepdigit(_ str: String) -> Bool {
        let digits = str.replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: "-", with: "")
        guard digits.count >= 2, let first = digits.first, first.isNumber else { return false }
        return digits.allSatisfy { $0 == first }
    }

    static func isPalindrome(_ str: String) -> Bool {
        str.count >= 3 && String(str.reversed()) == str
    }

    static func isPhysicsConstant(_ value: Double) -> Bool {
        let constants: [Double] = [3.14159, 2.71828, 9.8, 6.626, 1.602, 299792458]
        return constants.contains { abs($0 - value) < 0.002 }
    }

    static func isPerfectPower(_ n: Int, exponent: Int) -> Bool {
        let root = Int((pow(Double(n), 1.0 / Double(exponent))).rounded())
        for candidate in max(0, root - 1)...(root + 1) {
            var power = 1
            for _ in 0..<exponent { power *= candidate }
            if power == n { return true }
        }
        return false
    }

    /// 1兆までのフィボナッチ数
    static let fibonacciNumbers: Set<Int> = {
        var set: Set<Int> = []
        var a = 1, b = 2
        while a <= 1_000_000_000_000 {
            set.insert(a)
            (a, b) = (b, a + b)
        }
        return set
    }()
}
