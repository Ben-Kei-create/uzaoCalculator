//
//  PlayerProgress.swift
//  UzaoCalucurate
//
//  経験値・記録・図鑑など、ずっと残る成績。UserDefaults に JSON で保存する（サーバーなし）。
//

import Foundation

nonisolated struct PlayerProgress: Codable, Equatable, Sendable {
    var xp = 0
    var totalCalcs = 0
    var seenLineIDs: Set<String> = []
    /// DrillLevel.rawValue → 最高点（10点満点）
    var drillBest: [String: Int] = [:]
    var drillPlays = 0
    var drillPerfectLevels: Set<String> = []
    var timeAttackBest = 0
    var timeAttackPlays = 0
    /// 最後に「今日の5問」を解いた日（yyyy-MM-dd）
    var dailyLastDate: String?
    var dailyStreak = 0
    var dailyBestStreak = 0
    /// yyyy-MM-dd → 点数（5点満点）
    var dailyScores: [String: Int] = [:]
    var divideByZeroCount = 0
    var pokeCount = 0
    var skinChanges = 0

    var level: Int { LevelSystem.level(forXP: xp) }

    init() {}

    // 項目を足しても古い保存データが読めるよう、全部 decodeIfPresent にする
    enum CodingKeys: String, CodingKey {
        case xp, totalCalcs, seenLineIDs, drillBest, drillPlays, drillPerfectLevels
        case timeAttackBest, timeAttackPlays, dailyLastDate, dailyStreak, dailyBestStreak, dailyScores
        case divideByZeroCount, pokeCount, skinChanges
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        totalCalcs = try c.decodeIfPresent(Int.self, forKey: .totalCalcs) ?? 0
        seenLineIDs = try c.decodeIfPresent(Set<String>.self, forKey: .seenLineIDs) ?? []
        drillBest = try c.decodeIfPresent([String: Int].self, forKey: .drillBest) ?? [:]
        drillPlays = try c.decodeIfPresent(Int.self, forKey: .drillPlays) ?? 0
        drillPerfectLevels = try c.decodeIfPresent(Set<String>.self, forKey: .drillPerfectLevels) ?? []
        timeAttackBest = try c.decodeIfPresent(Int.self, forKey: .timeAttackBest) ?? 0
        timeAttackPlays = try c.decodeIfPresent(Int.self, forKey: .timeAttackPlays) ?? 0
        dailyLastDate = try c.decodeIfPresent(String.self, forKey: .dailyLastDate)
        dailyStreak = try c.decodeIfPresent(Int.self, forKey: .dailyStreak) ?? 0
        dailyBestStreak = try c.decodeIfPresent(Int.self, forKey: .dailyBestStreak) ?? 0
        dailyScores = try c.decodeIfPresent([String: Int].self, forKey: .dailyScores) ?? [:]
        divideByZeroCount = try c.decodeIfPresent(Int.self, forKey: .divideByZeroCount) ?? 0
        pokeCount = try c.decodeIfPresent(Int.self, forKey: .pokeCount) ?? 0
        skinChanges = try c.decodeIfPresent(Int.self, forKey: .skinChanges) ?? 0
    }
}

/// レベルと称号
nonisolated enum LevelSystem {
    static let maxLevel = 50

    /// level → level+1 に必要な経験値
    static func xpToNext(from level: Int) -> Int {
        40 + 25 * (level - 1)
    }

    /// そのレベルになるのに必要な累計経験値
    static func totalXP(toReach level: Int) -> Int {
        guard level > 1 else { return 0 }
        return (1..<level).reduce(0) { $0 + xpToNext(from: $1) }
    }

    static func level(forXP xp: Int) -> Int {
        var level = 1
        while level < maxLevel && xp >= totalXP(toReach: level + 1) {
            level += 1
        }
        return level
    }

    /// 今のレベルの中での進み具合（0〜1）
    static func progress(forXP xp: Int) -> Double {
        let level = level(forXP: xp)
        guard level < maxLevel else { return 1 }
        let start = totalXP(toReach: level)
        let need = xpToNext(from: level)
        return min(1, max(0, Double(xp - start) / Double(need)))
    }

    static func title(for level: Int) -> String {
        titles[min(max(level, 1), titles.count) - 1]
    }

    /// Lv1〜50 の称号
    static let titles: [String] = [
        "電卓見習い", "テンキー初心者", "イコール押し係", "小数点デビュー", "暗算のたまご",
        "繰り上がり職人", "九九の番人", "ざっくり見積もり屋", "桁数ハンター", "割り算の旅人",
        "概算ルーキー", "おつり計算係", "割り勘マスター", "レジ前の賢者", "目分量の達人",
        "四捨五入の使い手", "パーセント探偵", "見積もり中級者", "誤差5%の女神に愛されし者", "数字ソムリエ",
        "素数コレクター", "ゾロ目の申し子", "完全数の求道者", "フェルミ推定見習い", "桁感の鬼",
        "ウザオの好敵手", "電卓いらず", "暗算の剣士", "見積もり上級者", "数字の魔術師",
        "連続合格マシン", "誤差ゼロの狩人", "そろばん魂", "概算の哲学者", "ウザオが認めた者",
        "数の大地の開拓者", "暗算の賢者", "見積もり仙人", "数字と話せる人", "ウザオの師匠",
        "伝説の電卓使い", "桁を統べる者", "見積もりの神童", "人間計算機", "数の宇宙の旅人",
        "暗算の皇帝", "見積もり大明神", "ウザオの天敵", "数字そのもの", "ウザオを超えし者",
    ]
}
