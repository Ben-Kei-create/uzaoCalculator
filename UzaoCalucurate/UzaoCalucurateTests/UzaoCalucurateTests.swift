//
//  UzaoCalucurateTests.swift
//  UzaoCalucurateTests
//

import Foundation
import Testing
@testable import UzaoCalucurate

@MainActor
struct UzaoBrainTests {

    /// テストごとに空の保存領域を使う
    private func makeDefaults() -> UserDefaults {
        UserDefaults(suiteName: "test.\(UUID().uuidString)")!
    }

    private func makeBrain(estimate: Bool = false) -> UzaoBrain {
        let brain = UzaoBrain(defaults: makeDefaults())
        brain.estimateModeEnabled = estimate
        return brain
    }

    private func press(_ brain: UzaoBrain, _ keys: String) {
        for key in keys {
            brain.input(key: String(key))
        }
    }

    @Test func addition() {
        let brain = makeBrain()
        press(brain, "12+30=")
        #expect(brain.displayValue == "42")
    }

    @Test func decimalSumIsRounded() {
        let brain = makeBrain()
        press(brain, "0.1+0.2=")
        #expect(brain.displayValue == "0.3")
    }

    @Test func divisionByZeroStopsTheChain() {
        let brain = makeBrain()
        press(brain, "1÷0+")
        #expect(brain.displayValue == "エラー")
        press(brain, "5=")
        #expect(brain.displayValue == "5")
    }

    @Test func hugeResultDoesNotCrash() {
        let brain = makeBrain()
        press(brain, "999999999999×999999999999=")
        #expect(brain.displayValue != "エラー")
    }

    @Test func inputIsLimitedToTwelveDigits() {
        let brain = makeBrain()
        press(brain, "1234567890123")
        #expect(brain.displayValue == "123456789012")
    }

    @Test func negativeSecondOperand() {
        let brain = makeBrain()
        press(brain, "8×±5=")
        #expect(brain.displayValue == "-40")
    }

    @Test func estimateModeHidesAnswerUntilEstimated() {
        let brain = makeBrain(estimate: true)
        press(brain, "48×52=")
        #expect(brain.isEstimating)
        #expect(brain.displayValue == "?")

        // 空のままでは答えが出ない
        press(brain, "=")
        #expect(brain.isEstimating)

        press(brain, "2500=")
        #expect(!brain.isEstimating)
        #expect(brain.displayValue == "2496")
        #expect(brain.stats.attempts == 1)
        #expect(brain.stats.passes == 1)
    }

    @Test func clearTwiceCancelsEstimate() {
        let brain = makeBrain(estimate: true)
        press(brain, "48×52=")
        press(brain, "9C")
        #expect(brain.isEstimating)
        press(brain, "C")
        #expect(!brain.isEstimating)
        #expect(brain.displayValue == "0")
        #expect(brain.stats.attempts == 0)
    }

    @Test func easyCalculationIsNotChallenged() {
        let brain = makeBrain(estimate: true)
        press(brain, "7×8=")
        #expect(!brain.isEstimating)
        #expect(brain.displayValue == "56")
    }

    @Test func statsAndModeArePersisted() {
        let defaults = makeDefaults()
        let first = UzaoBrain(defaults: defaults)
        press(first, "48×52=2500=")
        first.estimateModeEnabled = false

        let second = UzaoBrain(defaults: defaults)
        #expect(second.stats.attempts == 1)
        #expect(!second.estimateModeEnabled)
    }

    @Test func primeBadgeIsPersisted() {
        let defaults = makeDefaults()
        let first = UzaoBrain(defaults: defaults)
        press(first, "3+4=")

        let second = UzaoBrain(defaults: defaults)
        #expect(second.badges.first { $0.type == .prime }?.isUnlocked == true)
    }
}

@MainActor
struct EstimateJudgeTests {

    @Test(arguments: [
        (100.0, 100.0, EstimateVerdict.exact),
        (104.0, 100.0, EstimateVerdict.close),
        (118.0, 100.0, EstimateVerdict.fair),
        (180.0, 100.0, EstimateVerdict.rough),
        (1000.0, 100.0, EstimateVerdict.off),
        (-100.0, 100.0, EstimateVerdict.off),
        (-98.0, -100.0, EstimateVerdict.close),
        (0.0, 0.0, EstimateVerdict.exact),
        (1.0, 0.0, EstimateVerdict.off),
    ])
    func verdicts(estimate: Double, actual: Double, expected: EstimateVerdict) {
        #expect(EstimateJudge.judge(estimate: estimate, actual: actual) == expected)
    }

    @Test func streakResetsOnFailure() {
        var stats = EstimateStats()
        stats.record(.exact)
        stats.record(.fair)
        stats.record(.off)
        #expect(stats.attempts == 3)
        #expect(stats.passes == 2)
        #expect(stats.currentStreak == 0)
        #expect(stats.bestStreak == 2)
    }
}
