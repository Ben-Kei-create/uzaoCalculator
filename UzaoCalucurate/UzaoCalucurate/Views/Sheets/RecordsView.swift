//
//  RecordsView.swift
//  UzaoCalucurate
//
//  レベル・称号・成績・今日の5問のカレンダー。
//

import SwiftUI

struct RecordsView: View {
    @ObservedObject var brain: UzaoBrain

    private var progress: PlayerProgress { brain.progress }

    var body: some View {
        SheetContainer(title: "記録") {
            ScrollView {
                VStack(spacing: 16) {
                    levelCard
                    dailyCard
                    statsGrid
                    titlesCard
                }
                .padding()
            }
        }
    }

    private var levelCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Lv\(brain.level)　\(brain.levelTitle)")
                .font(.system(size: 20, weight: .heavy))
                .foregroundColor(.white)
            ProgressView(value: brain.levelProgress).tint(SheetStyle.accent)
            if brain.level < LevelSystem.maxLevel {
                let next = LevelSystem.totalXP(toReach: brain.level + 1) - progress.xp
                Text("次のレベルまで \(next) XP（累計 \(progress.xp) XP）")
                    .font(.system(size: 12)).foregroundColor(.gray)
            } else {
                Text("最高レベルです。").font(.system(size: 12)).foregroundColor(.gray)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(SheetStyle.card))
    }

    /// 直近14日の「今日の5問」
    private var dailyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("今日の5問　連続 \(progress.dailyStreak)日（最高 \(progress.dailyBestStreak)日）")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white)
            HStack(spacing: 6) {
                ForEach(lastDays(14), id: \.self) { key in
                    let score = progress.dailyScores[key]
                    VStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(score == nil ? Color.white.opacity(0.08) : SheetStyle.accent.opacity(0.35 + 0.13 * Double(score ?? 0)))
                            .frame(height: 22)
                            .overlay(Text(score.map { "\($0)" } ?? "").font(.system(size: 10, weight: .bold)).foregroundColor(.white))
                        Text(String(key.suffix(2)))
                            .font(.system(size: 8))
                            .foregroundColor(.gray)
                    }
                }
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(SheetStyle.card))
    }

    private var statsGrid: some View {
        let items: [(String, String)] = [
            ("累計の計算", "\(progress.totalCalcs)回"),
            ("見積もり", "\(brain.stats.attempts)回"),
            ("合格率", "\(Int((brain.stats.passRate * 100).rounded()))%"),
            ("最高連続合格", "\(brain.stats.bestStreak)"),
            ("ぴったり", "\(brain.stats.exacts)回"),
            ("ドリル初級", "\(progress.drillBest[DrillLevel.easy.rawValue] ?? 0)/10"),
            ("ドリル中級", "\(progress.drillBest[DrillLevel.normal.rawValue] ?? 0)/10"),
            ("ドリル上級", "\(progress.drillBest[DrillLevel.hard.rawValue] ?? 0)/10"),
            ("60秒チャレンジ", "\(progress.timeAttackBest)問"),
            ("バッジ", "\(brain.unlockedBadgeCount)/\(brain.badges.count)"),
            ("セリフ図鑑", "\(brain.seenLineCount)/\(UzaoLines.totalCount)"),
            ("ウザオをつついた", "\(progress.pokeCount)回"),
        ]
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(items.indices, id: \.self) { index in
                let item = items[index]
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.0).font(.system(size: 11)).foregroundColor(.gray)
                    Text(item.1).font(.system(size: 20, weight: .heavy, design: .rounded)).foregroundColor(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(SheetStyle.card))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var titlesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("称号").font(.system(size: 15, weight: .bold)).foregroundColor(.white)
            ForEach(1...LevelSystem.maxLevel, id: \.self) { level in
                HStack {
                    Text("Lv\(level)").font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(.gray).frame(width: 44, alignment: .leading)
                    Text(level <= brain.level ? LevelSystem.title(for: level) : "？？？")
                        .font(.system(size: 13))
                        .foregroundColor(level <= brain.level ? .white : .gray)
                    Spacer()
                    if let skin = Skin.all.first(where: { $0.unlockLevel == level && level > 1 }) {
                        Text("着せ替え「\(skin.name)」").font(.system(size: 10)).foregroundColor(SheetStyle.accent)
                    }
                }
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(SheetStyle.card))
    }

    private func lastDays(_ count: Int) -> [String] {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let today = Date()
        return (0..<count).reversed().map { offset in
            formatter.string(from: today.addingTimeInterval(Double(-offset) * 86_400))
        }
    }
}
