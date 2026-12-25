//
//  UzaoBrain.swift
//  UzaoCalculator
//
//  電卓の計算・見積もり・ドリル・経験値・バッジ・図鑑をまとめて動かす本体。
//  画面（2D/3D）はこのクラスの @Published を見て描くだけにする。
//

import Foundation
import SwiftUI
import Combine

/// 画面上部に出る通知（バッジ獲得・レベルアップ・着せ替え解放）
struct GameToast: Identifiable, Equatable {
    let id: Int
    let icon: String
    let title: String
    let detail: String
}

/// ドリル・今日の5問・60秒チャレンジの結果
struct SessionResult: Identifiable, Equatable {
    let id = UUID()
    let mode: PlayMode
    let passes: Int
    let total: Int
    let isNewBest: Bool
    let bestLabel: String
    let xpGained: Int
    let comment: String
    let mood: UzaoMood
    let verdicts: [EstimateVerdict]
    /// 今日の5問を2回目以降に解いた時（記録には残らない）
    let isPractice: Bool
}

/// 経験値が入った時の「+12」表示用
struct XPGain: Equatable {
    let amount: Int
    let id: Int
}

/// 見積もり判定が出た時の演出用
struct VerdictEvent: Equatable {
    let verdict: EstimateVerdict
    let combo: Int
    let id: Int
}

final class UzaoBrain: ObservableObject {
    // MARK: - Published Properties
    @Published var displayValue: String = "0"
    @Published var uzaoMessage: String = "計算を始めましょう..."
    @Published private(set) var reaction = UzaoReaction(mood: .neutral, id: 0)
    /// 今のセリフがはじめて見るもの（図鑑に新しく載った）なら true
    @Published private(set) var isNewLine = false
    @Published var badges: [Badge] = []
    @Published var clickCount: Int = 0
    @Published private(set) var stats = EstimateStats()
    @Published private(set) var progress = PlayerProgress()
    /// 見積もり入力を待っている間は true
    @Published private(set) var isEstimating = false
    @Published var estimateModeEnabled: Bool = true {
        didSet {
            defaults.set(estimateModeEnabled, forKey: Keys.estimateMode)
            if !estimateModeEnabled && isEstimating { clear() }
        }
    }
    @Published private(set) var mode: PlayMode = .calculator
    @Published private(set) var sessionIndex = 0
    @Published private(set) var sessionTotal = 0
    @Published private(set) var sessionPasses = 0
    @Published private(set) var timeAttackDeadline: Date?
    /// 結果シートに出す（少し遅らせてセットする）
    @Published var sessionResult: SessionResult?
    /// 直近の結果（テスト・再挑戦用。すぐにセットされる）
    @Published private(set) var lastSessionResult: SessionResult?
    @Published private(set) var toast: GameToast?
    @Published private(set) var xpGain: XPGain?
    @Published private(set) var verdictEvent: VerdictEvent?

    var level: Int { progress.level }
    var levelTitle: String { LevelSystem.title(for: level) }
    var levelProgress: Double { LevelSystem.progress(forXP: progress.xp) }
    var combo: Int { stats.currentStreak }
    var unlockedBadgeCount: Int { badges.filter(\.isUnlocked).count }
    var seenLineCount: Int { progress.seenLineIDs.count }
    var hasPlayedDailyToday: Bool { progress.dailyScores[dateKey(for: now())] != nil }
    /// ドリル等で答えを見せたあと、次のキーを待っている
    var isWaitingForNext: Bool { awaitingNext }
    /// 今出している問題（ドリル等の間だけ）
    var currentProblem: Problem? {
        mode.isSession && sessionIndex < problems.count ? problems[sessionIndex] : nil
    }

    /// テストで時刻を固定するため
    var now: () -> Date = { Date() }
    /// 結果シートを出すまでの間（テストでは0にする）
    var resultDelay: TimeInterval = 1.4

    // MARK: - Private Properties
    private var currentInput: String = "0"
    private var previousValue: Double = 0
    private var operation: String? = nil
    private var shouldResetDisplay: Bool = false
    private var estimateInput: String = ""
    /// 見積もり中に演算子を続けて押した時、見積もり後に続ける演算子
    private var pendingChainOperator: String?
    private let defaults: UserDefaults
    private let maxDigits = 12
    private var eventCounter = 0
    private var pendingToasts: [GameToast] = []
    private var sessionPokes = 0

    // セッション（ドリル等）
    private var problems: [Problem] = []
    private var verdicts: [EstimateVerdict] = []
    private var awaitingNext = false
    private var sessionFinished = false

    private enum Keys {
        static let badges = "badges"
        static let stats = "estimateStats"
        static let estimateMode = "estimateModeEnabled"
        static let progress = "playerProgress"
    }

    // MARK: - Initialization
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        initializeBadges()
        stats = load(EstimateStats.self, forKey: Keys.stats) ?? EstimateStats()
        progress = load(PlayerProgress.self, forKey: Keys.progress) ?? PlayerProgress()
        // init 内の代入では didSet は呼ばれない
        estimateModeEnabled = defaults.object(forKey: Keys.estimateMode) as? Bool ?? true
    }

    private func initializeBadges() {
        let saved = load([Badge].self, forKey: Keys.badges) ?? []
        badges = BadgeType.allCases.map { type in
            saved.first { $0.type == type } ?? Badge(type: type)
        }
    }

    private func load<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private func saveProgress() {
        save(progress, forKey: Keys.progress)
    }

    private func nextID() -> Int {
        eventCounter += 1
        return eventCounter
    }

    // MARK: - Input Handling
    func input(key: String) {
        if mode.isSession {
            inputSession(key: key)
            return
        }
        if isEstimating {
            inputEstimate(key: key)
            return
        }

        switch key {
        case "0"..."9":
            resetInputIfNeeded()
            if currentInput == "0" {
                currentInput = key
            } else if currentInput == "-0" {
                currentInput = "-" + key
            } else if digitCount(currentInput) < maxDigits {
                currentInput += key
            }
            displayValue = currentInput

        case ".":
            resetInputIfNeeded()
            if !currentInput.contains(".") {
                currentInput += "."
                displayValue = currentInput
            }

        case "+", "-", "×", "÷":
            if let op = operation, !shouldResetDisplay {
                let current = Double(currentInput) ?? 0
                // 見積もりモードでは、途中の答えも先に見積もらせる（演算子を続けて押して答えを盗み見る抜け道をふさぐ）
                if shouldAsk(lhs: previousValue, rhs: current, op: op) {
                    pendingChainOperator = key
                    beginEstimate(op: op, rhs: current)
                    return
                }
                // 0で割った場合は、続きの演算子を受け付けない
                guard calculate() else { return }
            }
            previousValue = Double(currentInput) ?? 0
            operation = key
            shouldResetDisplay = true

        case "=":
            requestAnswer()

        case "C":
            clear()

        case "±":
            // 演算子の直後は、次の数の符号を入力し始める
            if shouldResetDisplay && operation != nil {
                currentInput = "-0"
                shouldResetDisplay = false
            } else {
                currentInput = toggledSign(currentInput)
            }
            displayValue = currentInput

        case "%":
            if let value = Double(currentInput) {
                currentInput = formatResult(value / 100)
                displayValue = currentInput
            }

        default:
            break
        }
    }

    /// 見積もり入力の編集（電卓の見積もり・ドリル共通）。編集したら true
    private func editEstimate(key: String) -> Bool {
        switch key {
        case "0"..."9":
            if estimateInput == "0" {
                estimateInput = key
            } else if estimateInput == "-0" {
                estimateInput = "-" + key
            } else if digitCount(estimateInput) < maxDigits {
                estimateInput += key
            }
        case ".":
            if !estimateInput.contains(".") {
                estimateInput += (estimateInput.isEmpty || estimateInput == "-") ? "0." : "."
            }
        case "±":
            if estimateInput.hasPrefix("-") {
                estimateInput.removeFirst()
            } else {
                estimateInput = "-" + estimateInput
            }
        default:
            return false
        }
        displayValue = estimateInput.isEmpty ? "?" : estimateInput
        return true
    }

    /// 電卓での見積もり入力中のキー操作。テンキーをそのまま使う
    private func inputEstimate(key: String) {
        if editEstimate(key: key) { return }
        switch key {
        case "=":
            submitEstimate()
        case "C":
            // 入力があれば消す。空なら計算ごと取りやめる
            if estimateInput.isEmpty {
                clear()
                return
            }
            estimateInput = ""
            displayValue = "?"
        default:
            break
        }
    }

    private func shouldAsk(lhs: Double, rhs: Double, op: String) -> Bool {
        let isDivisionByZero = op == "÷" && rhs == 0
        return estimateModeEnabled && !isDivisionByZero
            && EstimateJudge.shouldChallenge(lhs: lhs, rhs: rhs, operation: op)
    }

    private func requestAnswer() {
        guard let op = operation else { return }
        let currentValue = Double(currentInput) ?? 0
        if shouldAsk(lhs: previousValue, rhs: currentValue, op: op) {
            beginEstimate(op: op, rhs: currentValue)
        } else {
            calculate()
        }
    }

    private func beginEstimate(op: String, rhs: Double) {
        isEstimating = true
        estimateInput = ""
        displayValue = "?"
        let question = "\(formatResult(previousValue))\(op)\(formatResult(rhs))"
        let index = Int.random(in: 0..<UzaoLines.estimatePrompts.count)
        let text = UzaoLines.estimatePrompts[index].replacingOccurrences(of: "{q}", with: question)
        say(text, mood: .smug, id: "ask.\(index)")
    }

    private func submitEstimate() {
        // 何も入力せずに答えは見せない
        guard let estimate = Double(estimateInput) else { return }
        isEstimating = false
        estimateInput = ""
        guard calculate(sayLine: false), let actual = Double(currentInput) else {
            pendingChainOperator = nil
            return
        }

        let verdict = EstimateJudge.judge(estimate: estimate, actual: actual)
        applyVerdict(verdict, prefix: "予想 \(formatResult(estimate))：")

        // 演算子の連続入力で見積もりを挟んだ時は、その演算子で計算を続ける
        if let chained = pendingChainOperator {
            pendingChainOperator = nil
            previousValue = actual
            operation = chained
            shouldResetDisplay = true
        }
    }

    /// 見積もり判定の記録・経験値・セリフ（電卓・ドリル共通）
    private func applyVerdict(_ verdict: EstimateVerdict, prefix: String, speak: Bool = true) {
        let previousStreak = stats.currentStreak
        stats.record(verdict)
        save(stats, forKey: Keys.stats)

        // 連続合格ほど経験値が増える（最大2倍）
        let multiplier = 1.0 + Double(min(stats.currentStreak, 10)) * 0.1
        addXP(Int((Double(verdict.xp) * multiplier).rounded()))
        verdictEvent = VerdictEvent(verdict: verdict, combo: stats.currentStreak, id: nextID())
        checkEstimateBadges(verdict)

        guard speak else { return }
        if verdict.isPass, let combo = UzaoLines.combos.first(where: { $0.0 == stats.currentStreak }) {
            say(combo.1, mood: combo.2, id: "combo.\(combo.0)", prefix: prefix)
        } else if !verdict.isPass && previousStreak >= 3 {
            let picked = pick("break", UzaoLines.comboBreak)
            say(picked.text, mood: picked.mood, id: picked.id, prefix: prefix)
        } else {
            let comments = verdict.comments
            let index = Int.random(in: 0..<comments.count)
            say(comments[index], mood: verdict.mood, id: "verdict.\(verdict.key).\(index)", prefix: prefix)
        }
    }

    private func toggledSign(_ str: String) -> String {
        if str.hasPrefix("-") { return String(str.dropFirst()) }
        return str == "0" ? str : "-" + str
    }

    private func digitCount(_ str: String) -> Int {
        str.filter { $0.isNumber }.count
    }

    /// 計算結果や演算子入力の直後に数字・小数点が押されたら、入力を新しく始める
    private func resetInputIfNeeded() {
        if shouldResetDisplay {
            currentInput = "0"
            shouldResetDisplay = false
        }
    }

    // MARK: - Calculation
    /// 計算できたら true
    @discardableResult
    func calculate(sayLine: Bool = true) -> Bool {
        guard let op = operation else { return false }

        let currentValue = Double(currentInput) ?? 0
        var result: Double = 0

        // 0で割る場合はエラー表示
        if op == "÷" && currentValue == 0 {
            progress.divideByZeroCount += 1
            saveProgress()
            unlock(.zeroDivide, message: "0で割ろうとしました。")
            showError(pick("div0", UzaoLines.divideByZero))
            return false
        }

        switch op {
        case "+": result = previousValue + currentValue
        case "-": result = previousValue - currentValue
        case "×": result = previousValue * currentValue
        case "÷": result = previousValue / currentValue
        default: return false
        }

        guard result.isFinite else {
            showError(pick("ovf", UzaoLines.overflow))
            return false
        }

        let resultString = formatResult(result)
        displayValue = resultString
        currentInput = resultString
        operation = nil
        shouldResetDisplay = true

        clickCount += 1
        progress.totalCalcs += 1
        saveProgress()
        addXP(2)

        for (type, message) in BadgeRules.badges(forResult: result, text: resultString) {
            unlock(type, message: message)
        }
        checkHabitBadges()

        if sayLine {
            generateUzaoMessage(for: resultString, value: result)
        }
        return true
    }

    private func showError(_ line: (id: String, text: String, mood: UzaoMood)) {
        displayValue = "エラー"
        currentInput = "0"
        operation = nil
        shouldResetDisplay = true
        pendingChainOperator = nil
        say(line.text, mood: line.mood, id: line.id)
    }

    func formatResult(_ value: Double) -> String {
        if value == 0 { return "0" }
        if value.rounded() == value && abs(value) < 1e15 {
            return String(format: "%.0f", value)
        }
        // 有効数字10桁に丸める（0.1 + 0.2 は 0.3 になる）
        return String(format: "%.10g", value)
    }

    // MARK: - Uzao Lines
    private func say(_ text: String, mood: UzaoMood, id: String?, prefix: String = "") {
        uzaoMessage = prefix + text
        reaction = UzaoReaction(mood: mood, id: nextID())
        if let id {
            let inserted = progress.seenLineIDs.insert(id).inserted
            isNewLine = inserted
            if inserted {
                saveProgress()
                if progress.seenLineIDs.count * 2 >= UzaoLines.totalCount {
                    unlock(.dexHalf, message: "セリフ図鑑が半分うまりました。")
                }
            }
        } else {
            isNewLine = false
        }
    }

    private func pick(_ prefix: String, _ items: [(String, UzaoMood)]) -> (id: String, text: String, mood: UzaoMood) {
        let index = Int.random(in: 0..<items.count)
        return ("\(prefix).\(index)", items[index].0, items[index].1)
    }

    private func generateUzaoMessage(for result: String, value: Double) {
        if let entry = UzaoLines.numbers[result] {
            say(entry.0, mood: entry.1, id: "num.\(result)")
            return
        }
        if let rapid = UzaoLines.rapid.first(where: { $0.0 == clickCount }) {
            say(rapid.1, mood: rapid.2, id: "rapid.\(rapid.0)")
            return
        }
        let isInteger = value.rounded() == value
        let picked: (id: String, text: String, mood: UzaoMood)
        if value < 0 {
            picked = pick("neg", UzaoLines.negative)
        } else if value != 0 && abs(value) < 0.001 {
            picked = pick("tiny", UzaoLines.tiny)
        } else if abs(value) >= 1e8 {
            picked = pick("huge", UzaoLines.huge)
        } else if BadgeRules.isRepdigit(result) {
            picked = pick("rep", UzaoLines.repdigit)
        } else if isInteger && value >= 100 && BadgeRules.isPalindrome(result) {
            picked = pick("pal", UzaoLines.palindrome)
        } else if !isInteger {
            picked = pick("dec", UzaoLines.decimal)
        } else if value >= 100 && value.truncatingRemainder(dividingBy: 100) == 0 {
            picked = pick("round", UzaoLines.round)
        } else {
            picked = pick("gen", UzaoLines.generic)
        }
        say(picked.text, mood: picked.mood, id: picked.id)
    }

    /// 3D のウザオをタップした時
    func poke() {
        sessionPokes += 1
        progress.pokeCount += 1
        saveProgress()
        if progress.pokeCount >= 50 {
            unlock(.poke50, message: "ウザオを50回つつきました。")
        }
        let lines = UzaoLines.pokes
        let index = sessionPokes <= lines.count ? sessionPokes - 1 : Int.random(in: 8..<lines.count)
        if mode.isSession || isEstimating {
            // 問題文を消さないよう、表情だけ変える
            reaction = UzaoReaction(mood: lines[index].1, id: nextID())
        } else {
            say(lines[index].0, mood: lines[index].1, id: "poke.\(index)")
        }
    }

    // MARK: - Experience
    private func addXP(_ amount: Int) {
        guard amount > 0 else { return }
        let oldLevel = progress.level
        progress.xp += amount
        saveProgress()
        xpGain = XPGain(amount: amount, id: nextID())
        let newLevel = progress.level
        guard newLevel > oldLevel else { return }

        let line = pick("lvup", UzaoLines.levelUps)
        progress.seenLineIDs.insert(line.id)
        saveProgress()
        enqueue(icon: "arrow.up.circle.fill",
                title: "レベル\(newLevel)「\(LevelSystem.title(for: newLevel))」",
                detail: line.text)
        reaction = UzaoReaction(mood: line.mood, id: nextID())
        for skin in Skin.all where skin.unlockLevel > oldLevel && skin.unlockLevel <= newLevel {
            enqueue(icon: "paintpalette.fill", title: "着せ替え解放", detail: "「\(skin.name)」が使えるようになりました")
        }
        if newLevel >= 10 { unlock(.level10, message: "レベル10になりました。") }
        if newLevel >= 30 { unlock(.level30, message: "レベル30になりました。") }
    }

    // MARK: - Toasts
    private func enqueue(icon: String, title: String, detail: String) {
        let toast = GameToast(id: nextID(), icon: icon, title: title, detail: detail)
        if self.toast == nil {
            self.toast = toast
        } else {
            pendingToasts.append(toast)
        }
    }

    func dismissToast() {
        toast = pendingToasts.isEmpty ? nil : pendingToasts.removeFirst()
    }

    // MARK: - Badges
    private func unlock(_ type: BadgeType, message: String) {
        guard let index = badges.firstIndex(where: { $0.type == type && !$0.isUnlocked }) else { return }
        badges[index].isUnlocked = true
        badges[index].unlockedAt = now()
        badges[index].unlockedMessage = message
        save(badges, forKey: Keys.badges)
        enqueue(icon: type.symbol, title: "バッジ獲得", detail: type.displayName)
        addXP(25)
    }

    private func checkHabitBadges() {
        if clickCount >= 100 { unlock(.clicker, message: "100回連続計算達成！") }
        let total = progress.totalCalcs
        if total >= 10 { unlock(.calc10, message: "累計10回計算しました。") }
        if total >= 100 { unlock(.calc100, message: "累計100回計算しました。") }
        if total >= 1000 { unlock(.calc1000, message: "累計1000回計算しました。") }
        if total >= 10000 { unlock(.calc10000, message: "累計10000回計算しました。") }
        let hour = Calendar.current.component(.hour, from: now())
        if hour < 4 { unlock(.nightOwl, message: "深夜に計算しました。早く寝ましょう。") }
        if hour >= 5 && hour < 7 { unlock(.earlyBird, message: "朝早くから計算しました。") }
    }

    private func checkEstimateBadges(_ verdict: EstimateVerdict) {
        unlock(.firstEstimate, message: "はじめて見積もりをしました。")
        if verdict == .exact { unlock(.exactEstimate, message: "見積もりがぴったりでした。") }
        if stats.bestStreak >= 5 { unlock(.streak5, message: "5回連続で合格しました。") }
        if stats.bestStreak >= 20 { unlock(.streak20, message: "20回連続で合格しました。") }
        if stats.attempts >= 100 { unlock(.estimate100, message: "見積もりを100回しました。") }
        if stats.passes >= 50 { unlock(.sharpEye, message: "見積もりで50回合格しました。") }
    }

    /// 着せ替えを変えた時（画面から呼ぶ）
    func didChangeSkin() {
        progress.skinChanges += 1
        saveProgress()
        unlock(.skinChanger, message: "着せ替えを変えました。")
    }

    // MARK: - Sessions（ドリル・今日の5問・60秒チャレンジ）
    func start(_ newMode: PlayMode) {
        resetCalculatorState()
        sessionResult = nil
        mode = newMode
        problems = []
        verdicts = []
        sessionIndex = 0
        sessionPasses = 0
        awaitingNext = false
        sessionFinished = false
        timeAttackDeadline = nil

        let intro: String
        switch newMode {
        case .calculator:
            sessionTotal = 0
            let greeting = pick("greet", UzaoLines.greetings)
            say(greeting.text, mood: greeting.mood, id: greeting.id)
            return
        case .drill(let level):
            problems = ProblemFactory.drill(level: level)
            intro = (UzaoLines.sessionStart.randomElement() ?? "{mode}").replacingOccurrences(of: "{mode}", with: newMode.label)
        case .daily:
            problems = ProblemFactory.daily(dateKey: dateKey(for: now()))
            let practiceNote = hasPlayedDailyToday ? "（今日は解答済み。練習です）" : ""
            intro = (UzaoLines.dailyStart.randomElement() ?? "") + practiceNote
        case .timeAttack:
            problems = [ProblemFactory.timeAttack(index: 0)]
            timeAttackDeadline = now().addingTimeInterval(60)
            intro = UzaoLines.timeAttackStart.randomElement() ?? ""
        }
        sessionTotal = newMode == .timeAttack ? 0 : problems.count
        showQuestion(header: intro, mood: .smug)
    }

    /// 結果を閉じた後などに、同じ遊び方をもう一度
    func retry() {
        start(lastSessionResult?.mode ?? mode)
    }

    func exitSession() {
        start(.calculator)
    }

    private func showQuestion(header: String?, mood: UzaoMood) {
        guard sessionIndex < problems.count else { return }
        estimateInput = ""
        displayValue = "?"
        let problem = problems[sessionIndex]
        let count = sessionTotal > 0 ? "Q\(sessionIndex + 1)/\(sessionTotal)" : "Q\(sessionIndex + 1)"
        let question = "\(count)　\(problem.text) ≒ ?"
        uzaoMessage = header.map { "\($0)\n\(question)" } ?? question
        reaction = UzaoReaction(mood: mood, id: nextID())
        isNewLine = false
    }

    private func inputSession(key: String) {
        guard !sessionFinished else { return }
        if mode == .timeAttack, let deadline = timeAttackDeadline, now() >= deadline {
            finishSession()
            return
        }
        if awaitingNext {
            awaitingNext = false
            sessionIndex += 1
            showQuestion(header: nil, mood: .neutral)
            // 数字ならそのまま次の問題の入力として使う
            guard ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "±"].contains(key) else { return }
        }
        if editEstimate(key: key) { return }
        switch key {
        case "=":
            submitSessionAnswer()
        case "C":
            estimateInput = ""
            displayValue = "?"
        default:
            break
        }
    }

    private func submitSessionAnswer() {
        guard let estimate = Double(estimateInput), sessionIndex < problems.count else { return }
        let problem = problems[sessionIndex]
        let actual = problem.answer
        let verdict = EstimateJudge.judge(estimate: estimate, actual: actual)
        verdicts.append(verdict)
        if verdict.isPass { sessionPasses += 1 }

        if mode == .timeAttack {
            // テンポ重視：答えを一言だけ見せて、すぐ次の問題へ
            applyVerdict(verdict, prefix: "", speak: false)
            sessionIndex += 1
            problems.append(ProblemFactory.timeAttack(index: sessionIndex))
            let mark = verdict.isPass ? "○" : "×"
            showQuestion(header: "\(mark) \(verdict.label)（答え \(formatResult(actual))）", mood: verdict.mood)
            return
        }

        applyVerdict(verdict, prefix: "予想\(formatResult(estimate))→\(formatResult(actual))　")
        displayValue = formatResult(actual)
        if sessionIndex + 1 >= problems.count {
            finishSession()
        } else {
            awaitingNext = true
        }
    }

    /// 60秒チャレンジの時間切れを確かめる（画面から定期的に呼ぶ）
    func tick() {
        guard mode == .timeAttack, !sessionFinished, let deadline = timeAttackDeadline else { return }
        if now() >= deadline { finishSession() }
    }

    private func finishSession() {
        guard !sessionFinished else { return }
        sessionFinished = true
        awaitingNext = false
        timeAttackDeadline = nil

        let passes = sessionPasses
        let total = mode == .timeAttack ? verdicts.count : problems.count
        var isNewBest = false
        var isPractice = false
        var bestLabel = ""
        var bonus = passes * 5

        switch mode {
        case .calculator:
            return
        case .drill(let level):
            progress.drillPlays += 1
            let old = progress.drillBest[level.rawValue] ?? 0
            if passes > old {
                progress.drillBest[level.rawValue] = passes
                isNewBest = true
            }
            bestLabel = "自己ベスト \(max(old, passes))/\(total)"
            unlock(.drillFirst, message: "ドリルをやりきりました。")
            if passes == total {
                progress.drillPerfectLevels.insert(level.rawValue)
                unlock(.drillPerfect, message: "ドリルで満点を取りました。")
                if level == .hard { unlock(.drillHardPerfect, message: "上級ドリルで満点を取りました。") }
            }
        case .daily:
            let today = dateKey(for: now())
            if progress.dailyScores[today] == nil {
                let yesterday = dateKey(for: now().addingTimeInterval(-86_400))
                progress.dailyStreak = progress.dailyLastDate == yesterday ? progress.dailyStreak + 1 : 1
                progress.dailyBestStreak = max(progress.dailyBestStreak, progress.dailyStreak)
                progress.dailyLastDate = today
                progress.dailyScores[today] = passes
                bonus += 50
                unlock(.dailyFirst, message: "今日の5問をはじめて解きました。")
                if progress.dailyStreak >= 7 { unlock(.daily7, message: "7日連続で解きました。") }
                if progress.dailyStreak >= 30 { unlock(.daily30, message: "30日連続で解きました。") }
            } else {
                isPractice = true
                bonus = 0
            }
            bestLabel = "連続 \(progress.dailyStreak)日（最高 \(progress.dailyBestStreak)日）"
        case .timeAttack:
            progress.timeAttackPlays += 1
            let old = progress.timeAttackBest
            if passes > old {
                progress.timeAttackBest = passes
                isNewBest = true
            }
            bestLabel = "自己ベスト \(max(old, passes))問"
            if passes >= 10 { unlock(.timeAttack10, message: "60秒で10問合格しました。") }
        }
        if isNewBest { bonus += 30 }
        saveProgress()
        addXP(bonus)

        let ratio = total == 0 ? 0 : Double(passes) / Double(total)
        let tier: Int
        if mode == .timeAttack {
            tier = passes >= 15 ? 4 : passes >= 10 ? 3 : passes >= 6 ? 2 : passes >= 3 ? 1 : 0
        } else {
            tier = ratio >= 1 ? 4 : ratio > 0.8 ? 3 : ratio > 0.5 ? 2 : ratio > 0.2 ? 1 : 0
        }
        let line = isNewBest ? pick("best", UzaoLines.newBest) : pick("result\(tier)", UzaoLines.sessionResults[tier])
        progress.seenLineIDs.insert(line.id)
        saveProgress()
        reaction = UzaoReaction(mood: line.mood, id: nextID())

        let result = SessionResult(mode: mode, passes: passes, total: total, isNewBest: isNewBest,
                                   bestLabel: bestLabel, xpGained: bonus, comment: line.text, mood: line.mood,
                                   verdicts: verdicts, isPractice: isPractice)
        lastSessionResult = result
        if resultDelay <= 0 {
            sessionResult = result
        } else {
            let delay = resultDelay
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                guard let self, self.lastSessionResult?.id == result.id else { return }
                self.sessionResult = result
            }
        }
    }

    private func dateKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    // MARK: - Clear
    private func resetCalculatorState() {
        currentInput = "0"
        displayValue = "0"
        previousValue = 0
        operation = nil
        shouldResetDisplay = false
        isEstimating = false
        estimateInput = ""
        pendingChainOperator = nil
    }

    func clear() {
        resetCalculatorState()
        clickCount = 0
        let greeting = pick("greet", UzaoLines.greetings)
        say(greeting.text, mood: greeting.mood, id: greeting.id)
    }

    /// 設定画面の「記録をリセット」
    func resetAllRecords() {
        progress = PlayerProgress()
        stats = EstimateStats()
        badges = BadgeType.allCases.map { Badge(type: $0) }
        saveProgress()
        save(stats, forKey: Keys.stats)
        save(badges, forKey: Keys.badges)
        toast = nil
        pendingToasts = []
        start(.calculator)
    }
}
