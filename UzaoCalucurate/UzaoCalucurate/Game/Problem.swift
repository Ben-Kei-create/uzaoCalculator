//
//  Problem.swift
//  UzaoCalucurate
//
//  ドリル・今日の5問・60秒チャレンジの問題づくり。
//

import Foundation

nonisolated enum DrillLevel: String, CaseIterable, Codable, Identifiable, Sendable {
    case easy, normal, hard

    var id: String { rawValue }

    var label: String {
        switch self {
        case .easy: return "初級"
        case .normal: return "中級"
        case .hard: return "上級"
        }
    }

    var detail: String {
        switch self {
        case .easy: return "2桁×1桁、3桁の足し引き"
        case .normal: return "2桁×2桁、割り算、4桁の足し引き"
        case .hard: return "3桁×2桁、4桁÷2桁、小数のかけ算"
        }
    }
}

/// 遊び方
nonisolated enum PlayMode: Equatable, Hashable, Sendable {
    case calculator
    case drill(DrillLevel)
    case daily
    case timeAttack

    var label: String {
        switch self {
        case .calculator: return "電卓"
        case .drill(let level): return "ドリル \(level.label)"
        case .daily: return "今日の5問"
        case .timeAttack: return "60秒チャレンジ"
        }
    }

    var isSession: Bool { self != .calculator }
}

nonisolated struct Problem: Equatable, Sendable {
    let lhs: Double
    let rhs: Double
    let op: String

    var answer: Double {
        switch op {
        case "+": return lhs + rhs
        case "-": return lhs - rhs
        case "×": return lhs * rhs
        case "÷": return lhs / rhs
        default: return 0
        }
    }

    var text: String {
        "\(Problem.format(lhs))\(op)\(Problem.format(rhs))"
    }

    static func format(_ value: Double) -> String {
        if value.rounded() == value && abs(value) < 1e15 {
            return String(format: "%.0f", value)
        }
        return String(format: "%.10g", value)
    }
}

/// 日付から毎日同じ問題を作るための、種つき乱数（SplitMix64）
nonisolated struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

nonisolated enum ProblemFactory {

    static func make<G: RandomNumberGenerator>(level: DrillLevel, using rng: inout G) -> Problem {
        switch level {
        case .easy:
            switch Int.random(in: 0..<3, using: &rng) {
            case 0:
                return Problem(lhs: d(12...99, &rng), rhs: d(3...9, &rng), op: "×")
            case 1:
                return Problem(lhs: d(100...999, &rng), rhs: d(100...999, &rng), op: "+")
            default:
                return Problem(lhs: d(300...999, &rng), rhs: d(100...299, &rng), op: "-")
            }
        case .normal:
            switch Int.random(in: 0..<4, using: &rng) {
            case 0:
                return Problem(lhs: d(12...99, &rng), rhs: d(12...99, &rng), op: "×")
            case 1:
                // 割り切れる割り算（3桁÷1桁）
                let divisor = d(3...9, &rng)
                let quotient = d(15...110, &rng)
                return Problem(lhs: divisor * quotient, rhs: divisor, op: "÷")
            case 2:
                return Problem(lhs: d(1000...9999, &rng), rhs: d(100...999, &rng), op: "+")
            default:
                return Problem(lhs: d(2000...9999, &rng), rhs: d(100...1999, &rng), op: "-")
            }
        case .hard:
            switch Int.random(in: 0..<4, using: &rng) {
            case 0:
                return Problem(lhs: d(101...999, &rng), rhs: d(12...99, &rng), op: "×")
            case 1:
                // 割り切れる割り算（4桁÷2桁）
                let divisor = d(12...99, &rng)
                let quotient = d(21...99, &rng)
                return Problem(lhs: divisor * quotient, rhs: divisor, op: "÷")
            case 2:
                // 小数×2桁（例 3.7×48）
                let tenths = d(11...99, &rng) / 10
                return Problem(lhs: tenths, rhs: d(12...99, &rng), op: "×")
            default:
                return Problem(lhs: d(101...999, &rng), rhs: d(101...999, &rng), op: "×")
            }
        }
    }

    static func drill(level: DrillLevel, count: Int = 10) -> [Problem] {
        var rng = SystemRandomNumberGenerator()
        return (0..<count).map { _ in make(level: level, using: &rng) }
    }

    /// 同じ日なら誰がやっても同じ5問（易→難）
    static func daily(dateKey: String) -> [Problem] {
        var rng = SeededGenerator(seed: seed(from: dateKey))
        let levels: [DrillLevel] = [.easy, .easy, .normal, .normal, .hard]
        return levels.map { make(level: $0, using: &rng) }
    }

    /// 60秒チャレンジ用。最初は易しく、だんだん難しく
    static func timeAttack(index: Int) -> Problem {
        var rng = SystemRandomNumberGenerator()
        let level: DrillLevel = index < 4 ? .easy : (index < 10 ? .normal : .hard)
        return make(level: level, using: &rng)
    }

    static func seed(from key: String) -> UInt64 {
        // FNV-1a（文字列から安定した数を作る。Hasher は起動ごとに変わるので使わない）
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in key.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return hash
    }

    private static func d<G: RandomNumberGenerator>(_ range: ClosedRange<Int>, _ rng: inout G) -> Double {
        Double(Int.random(in: range, using: &rng))
    }
}
