//
//  EstimateJudge.swift
//  UzaoCalucurate
//
//  「見積もってから答えを見る」モードの判定と成績。
//

import Foundation

/// 見積もりと実際の答えの近さを判定する
nonisolated enum EstimateVerdict: Equatable, Sendable {
    case exact      // ぴったり
    case close      // 誤差5%以内
    case fair       // 誤差20%以内
    case rough      // 半分〜2倍以内（桁感は合っている）
    case off        // それ以外

    /// 連続記録が続くかどうか（誤差20%以内を合格とする）
    var isPass: Bool {
        switch self {
        case .exact, .close, .fair: return true
        case .rough, .off: return false
        }
    }

    var comment: String {
        switch self {
        case .exact: return "ぴったり。電卓いらないのでは？"
        case .close: return "ほぼ正解。悔しいけど認めます。"
        case .fair: return "まあ合格。伸びしろですね。"
        case .rough: return "桁はギリ。雰囲気で生きてます？"
        case .off: return "どこから来たんです、その数字。"
        }
    }
}

nonisolated enum EstimateJudge {
    static func judge(estimate: Double, actual: Double) -> EstimateVerdict {
        if abs(estimate - actual) <= abs(actual) * 1e-9 { return .exact }
        // 答えが0のときは割合で比べられない
        guard actual != 0 else { return .off }

        let errorRate = abs(estimate - actual) / abs(actual)
        if errorRate <= 0.05 { return .close }
        if errorRate <= 0.20 { return .fair }

        let ratio = estimate / actual
        if ratio >= 0.5 && ratio <= 2.0 { return .rough }
        return .off
    }

    /// 暗算で済む計算まで毎回聞くと邪魔なので、×÷か3桁以上の数が絡む時だけ出題する
    static func shouldChallenge(lhs: Double, rhs: Double, operation: String) -> Bool {
        if operation == "×" || operation == "÷" {
            // 九九の範囲（1桁どうし）は出題しない
            return abs(lhs) >= 10 || abs(rhs) >= 10
        }
        return abs(lhs) >= 100 || abs(rhs) >= 100
    }
}

/// 見積もりの成績
nonisolated struct EstimateStats: Codable, Equatable {
    var attempts = 0
    var passes = 0
    var currentStreak = 0
    var bestStreak = 0

    mutating func record(_ verdict: EstimateVerdict) {
        attempts += 1
        if verdict.isPass {
            passes += 1
            currentStreak += 1
            bestStreak = max(bestStreak, currentStreak)
        } else {
            currentStreak = 0
        }
    }

    var summary: String {
        "合格 \(passes)/\(attempts)　連続 \(currentStreak)（最高 \(bestStreak)）"
    }
}
