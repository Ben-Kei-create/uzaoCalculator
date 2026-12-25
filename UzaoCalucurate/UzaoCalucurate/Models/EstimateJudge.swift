//
//  EstimateJudge.swift
//  UzaoCalucurate
//
//  「見積もってから答えを見る」の判定と成績。
//

import Foundation

/// 見積もりと実際の答えの近さを判定する
nonisolated enum EstimateVerdict: String, Equatable, CaseIterable, Codable, Sendable {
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

    /// 図鑑の id に使う
    var key: String { rawValue }

    /// 画面に出す短いラベル
    var label: String {
        switch self {
        case .exact: return "ぴったり"
        case .close: return "ほぼ正解"
        case .fair: return "合格"
        case .rough: return "おしい"
        case .off: return "はずれ"
        }
    }

    /// もらえる経験値
    var xp: Int {
        switch self {
        case .exact: return 30
        case .close: return 20
        case .fair: return 12
        case .rough: return 3
        case .off: return 1
        }
    }

    var mood: UzaoMood {
        switch self {
        case .exact: return .shocked
        case .close: return .impressed
        case .fair: return .happy
        case .rough: return .smug
        case .off: return .annoyed
        }
    }

    /// 判定ごとのセリフ（各10個）。並びを変えると図鑑の記録がずれるので、足す時は末尾に
    var comments: [String] {
        switch self {
        case .exact:
            return [
                "ぴったり。電卓いらないのでは？",
                "完全一致。…ズルしてませんよね？",
                "ぴったり賞。私の存在意義が揺らぎます。",
                "一の位まで合ってる。こわい。",
                "ぴったり。今日のあなたは冴えてます。",
                "誤差ゼロ。人間ですか？",
                "寸分違わず。お見事。",
                "完璧です。悔しいので拍手はしません。",
                "ぴったり。宝くじの番号も当ててください。",
                "一致。…私、要ります？",
            ]
        case .close:
            return [
                "ほぼ正解。悔しいけど認めます。",
                "誤差5%以内。なかなかの目です。",
                "かなり近い。センスありますね。",
                "おお、ほぼ当たり。",
                "ニアピン賞。もう少しでぴったりでした。",
                "いい線いってます。いい線です。",
                "この精度なら、買い物で困りませんね。",
                "近い！ 惜しい！ でも合格です。",
                "その感覚、大事にしてください。",
                "ほぼ正解。ちょっと見直しました。",
            ]
        case .fair:
            return [
                "まあ合格。伸びしろですね。",
                "誤差20%以内。ギリギリ合格です。",
                "合格。でも、まだまだ。",
                "大体合ってます。大体は。",
                "セーフ。次はもっと近づけましょう。",
                "合格ライン。私は甘くありませんよ。",
                "その見積もりで、まあ生きていけます。",
                "及第点です。",
                "雰囲気は合ってます。合格。",
                "悪くない。良くもない。合格。",
            ]
        case .rough:
            return [
                "桁はギリ。雰囲気で生きてます？",
                "半分から2倍の間。桁感だけは合格。",
                "おしい…とは言いにくい距離です。",
                "方向は合ってます。距離が遠いだけで。",
                "惜しくはない。でも遠くもない。",
                "その見積もりで買い物したら、レジで驚きますよ。",
                "もう少し、頭で計算してみましょう。",
                "大体の大体、ですね。",
                "勘に頼りすぎです。",
                "桁は合ってる。そこは褒めます。",
            ]
        case .off:
            return [
                "どこから来たんです、その数字。",
                "かすりもしません。",
                "桁から違います。もう一度どうぞ。",
                "その予想、自信ありました？",
                "大はずれ。電卓がある時代でよかったですね。",
                "…見なかったことにします。",
                "予想というより、願望ですね。",
                "答えと予想、別の計算をしてません？",
                "ちょっと何言ってるかわからない数字です。",
                "はずれ。でも、挑戦したことは評価します。",
            ]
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
nonisolated struct EstimateStats: Codable, Equatable, Sendable {
    var attempts = 0
    var passes = 0
    var currentStreak = 0
    var bestStreak = 0
    var exacts = 0

    mutating func record(_ verdict: EstimateVerdict) {
        attempts += 1
        if verdict == .exact { exacts += 1 }
        if verdict.isPass {
            passes += 1
            currentStreak += 1
            bestStreak = max(bestStreak, currentStreak)
        } else {
            currentStreak = 0
        }
    }

    var passRate: Double {
        attempts == 0 ? 0 : Double(passes) / Double(attempts)
    }

    var summary: String {
        "合格 \(passes)/\(attempts)　連続 \(currentStreak)（最高 \(bestStreak)）"
    }

    // 旧バージョンの保存データ（exacts なし）も読めるようにする
    enum CodingKeys: String, CodingKey {
        case attempts, passes, currentStreak, bestStreak, exacts
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        attempts = try c.decodeIfPresent(Int.self, forKey: .attempts) ?? 0
        passes = try c.decodeIfPresent(Int.self, forKey: .passes) ?? 0
        currentStreak = try c.decodeIfPresent(Int.self, forKey: .currentStreak) ?? 0
        bestStreak = try c.decodeIfPresent(Int.self, forKey: .bestStreak) ?? 0
        exacts = try c.decodeIfPresent(Int.self, forKey: .exacts) ?? 0
    }
}
