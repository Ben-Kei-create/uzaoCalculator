//
//  GameTests.swift
//  UzaoCalucurateTests
//
//  3D版で増えた仕組み（ドリル・今日の5問・60秒チャレンジ・経験値・バッジ・図鑑）のテスト。
//

import Foundation
import Testing
@testable import UzaoCalucurate

@MainActor
struct GameTests {

    private func makeDefaults() -> UserDefaults {
        UserDefaults(suiteName: "test.\(UUID().uuidString)")!
    }

    private func press(_ brain: UzaoBrain, _ keys: String) {
        for key in keys {
            brain.input(key: String(key))
        }
    }

    /// 今の問題に、ぴったりの答えを入れる
    private func answerExactly(_ brain: UzaoBrain) {
        guard let problem = brain.currentProblem else { return }
        press(brain, Problem.format(problem.answer))
        press(brain, "=")
    }

    @Test func chainedOperatorAsksForEstimateFirst() {
        let brain = UzaoBrain(defaults: makeDefaults())
        brain.estimateModeEnabled = true
        press(brain, "48×52+")
        #expect(brain.isEstimating)
        #expect(brain.displayValue == "?")
        press(brain, "2500=")
        #expect(brain.displayValue == "2496")
        // 続きの「+4」も3桁以上なので、また見積もりになる
        press(brain, "4=")
        #expect(brain.isEstimating)
        press(brain, "2500=")
        #expect(brain.displayValue == "2500")
    }

    @Test func drillPerfectRun() {
        let brain = UzaoBrain(defaults: makeDefaults())
        brain.resultDelay = 0
        brain.start(.drill(.easy))
        #expect(brain.sessionTotal == 10)
        for index in 0..<10 {
            answerExactly(brain)
            if index < 9 { press(brain, "C") }
        }
        let result = try! #require(brain.lastSessionResult)
        #expect(result.passes == 10)
        #expect(result.isNewBest)
        #expect(brain.progress.drillBest[DrillLevel.easy.rawValue] == 10)
        #expect(brain.badges.first { $0.type == .drillPerfect }?.isUnlocked == true)
        #expect(brain.sessionResult != nil)
    }

    @Test func drillDigitAfterAnswerStartsNextQuestion() {
        let brain = UzaoBrain(defaults: makeDefaults())
        brain.resultDelay = 0
        brain.start(.drill(.normal))
        answerExactly(brain)
        #expect(brain.isWaitingForNext)
        press(brain, "7")
        #expect(!brain.isWaitingForNext)
        #expect(brain.sessionIndex == 1)
        #expect(brain.displayValue == "7")
    }

    @Test func dailyStreakAndPractice() {
        let defaults = makeDefaults()
        let day1 = Date(timeIntervalSince1970: 1_800_000_000)

        let first = UzaoBrain(defaults: defaults)
        first.resultDelay = 0
        first.now = { day1 }
        first.start(.daily)
        #expect(first.sessionTotal == 5)
        for index in 0..<5 {
            answerExactly(first)
            if index < 4 { press(first, "C") }
        }
        #expect(first.progress.dailyStreak == 1)
        #expect(first.lastSessionResult?.isPractice == false)

        // 同じ日にもう一度：練習扱い
        first.start(.daily)
        for index in 0..<5 {
            answerExactly(first)
            if index < 4 { press(first, "C") }
        }
        #expect(first.lastSessionResult?.isPractice == true)
        #expect(first.progress.dailyStreak == 1)

        // 次の日：連続2日
        let second = UzaoBrain(defaults: defaults)
        second.resultDelay = 0
        second.now = { day1.addingTimeInterval(86_400) }
        second.start(.daily)
        for index in 0..<5 {
            answerExactly(second)
            if index < 4 { press(second, "C") }
        }
        #expect(second.progress.dailyStreak == 2)
    }

    @Test func dailyProblemsAreTheSameForTheSameDay() {
        #expect(ProblemFactory.daily(dateKey: "2026-12-25") == ProblemFactory.daily(dateKey: "2026-12-25"))
        #expect(ProblemFactory.daily(dateKey: "2026-12-25") != ProblemFactory.daily(dateKey: "2026-12-26"))
    }

    @Test func timeAttackEndsAfterSixtySeconds() {
        let brain = UzaoBrain(defaults: makeDefaults())
        brain.resultDelay = 0
        var clock = Date(timeIntervalSince1970: 1_800_000_000)
        brain.now = { clock }
        brain.start(.timeAttack)
        answerExactly(brain)
        answerExactly(brain)
        #expect(brain.sessionPasses == 2)
        clock = clock.addingTimeInterval(61)
        brain.tick()
        #expect(brain.lastSessionResult?.passes == 2)
        #expect(brain.progress.timeAttackBest == 2)
    }

    @Test func calculationsGiveExperience() {
        let brain = UzaoBrain(defaults: makeDefaults())
        brain.estimateModeEnabled = false
        let before = brain.progress.xp
        press(brain, "2+2=")
        #expect(brain.progress.xp > before)
        #expect(brain.progress.totalCalcs == 1)
    }

    @Test func linesAreRecordedInTheDex() {
        let brain = UzaoBrain(defaults: makeDefaults())
        brain.estimateModeEnabled = false
        press(brain, "40+2=")
        #expect(brain.progress.seenLineIDs.contains("num.42"))
        #expect(brain.uzaoMessage.contains("42"))
    }

    @Test func pokeCountsAndSpeaks() {
        let brain = UzaoBrain(defaults: makeDefaults())
        brain.poke()
        brain.poke()
        #expect(brain.progress.pokeCount == 2)
        #expect(brain.progress.seenLineIDs.contains("poke.1"))
    }

    @Test func progressIsPersisted() {
        let defaults = makeDefaults()
        let first = UzaoBrain(defaults: defaults)
        first.estimateModeEnabled = false
        press(first, "6×7=")
        let second = UzaoBrain(defaults: defaults)
        #expect(second.progress.totalCalcs == 1)
        #expect(second.progress.xp == first.progress.xp)
    }

    @Test func legacyStatsWithoutExactsStillLoad() throws {
        let json = #"{"attempts":3,"passes":2,"currentStreak":0,"bestStreak":2}"#.data(using: .utf8)!
        let stats = try JSONDecoder().decode(EstimateStats.self, from: json)
        #expect(stats.attempts == 3)
        #expect(stats.exacts == 0)
    }
}

@MainActor
struct ContentTests {

    @Test func lineIDsAreUnique() {
        let ids = UzaoLines.all.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test func thereAreAtLeastTenTimesTheOriginalLines() {
        // 3D化前のセリフは18本
        #expect(UzaoLines.totalCount >= 180)
    }

    @Test func levelSystem() {
        #expect(LevelSystem.level(forXP: 0) == 1)
        #expect(LevelSystem.totalXP(toReach: 2) == 40)
        #expect(LevelSystem.level(forXP: 40) == 2)
        #expect(LevelSystem.level(forXP: 10_000_000) == LevelSystem.maxLevel)
        #expect(LevelSystem.titles.count == LevelSystem.maxLevel)
    }

    @Test func skinsUnlockInOrder() {
        #expect(Skin.all.count == 10)
        #expect(Skin.all.map(\.unlockLevel) == Skin.all.map(\.unlockLevel).sorted())
        #expect(Set(Skin.all.map(\.id)).count == Skin.all.count)
    }

    @Test func badgeRules() {
        let types144 = BadgeRules.badges(forResult: 144, text: "144").map(\.0)
        #expect(types144.contains(.square))
        #expect(types144.contains(.fibonacci))
        let types64 = BadgeRules.badges(forResult: 64, text: "64").map(\.0)
        #expect(types64.contains(.powerOfTwo))
        #expect(types64.contains(.cube))
        #expect(!types64.contains(.square))
        #expect(BadgeRules.badges(forResult: 1729, text: "1729").map(\.0).contains(.taxicab))
        #expect(BadgeRules.badges(forResult: -5, text: "-5").map(\.0).contains(.negative))
        #expect(BadgeType.allCases.count == 44)
    }

    @Test func problemsHaveSensibleAnswers() {
        for level in DrillLevel.allCases {
            for problem in ProblemFactory.drill(level: level, count: 200) {
                #expect(problem.answer.isFinite)
                #expect(problem.answer > 0)
                if problem.op == "÷" {
                    // 割り算は割り切れるように作っている
                    #expect(problem.answer.rounded() == problem.answer)
                }
            }
        }
    }
}
