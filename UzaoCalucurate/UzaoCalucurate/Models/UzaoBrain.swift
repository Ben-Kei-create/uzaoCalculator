//
//  UzaoBrain.swift
//  UzaoCalculator
//
//  Created by AI Assistant
//

import Foundation
import SwiftUI
import Combine

class UzaoBrain: ObservableObject {
    // MARK: - Published Properties
    @Published var displayValue: String = "0"
    @Published var uzaoMessage: String = "計算を始めましょう..."
    @Published var badges: [Badge] = []
    @Published var clickCount: Int = 0
    @Published private(set) var stats = EstimateStats()
    /// 見積もり入力を待っている間は true
    @Published private(set) var isEstimating = false
    @Published var estimateModeEnabled: Bool = true {
        didSet {
            defaults.set(estimateModeEnabled, forKey: Keys.estimateMode)
            if !estimateModeEnabled && isEstimating { clear() }
        }
    }
    
    // MARK: - Private Properties
    private var currentInput: String = "0"
    private var previousValue: Double = 0
    private var operation: String? = nil
    private var shouldResetDisplay: Bool = false
    private var estimateInput: String = ""
    private let defaults: UserDefaults
    private let maxDigits = 12
    
    private enum Keys {
        static let badges = "badges"
        static let stats = "estimateStats"
        static let estimateMode = "estimateModeEnabled"
    }
    
    // MARK: - Uzao Messages Dictionary
    private let uzaoMessages: [String: String] = [
        "0": "無（ゼロ）。インドで発見された概念ですね。虚無です。",
        "1": "1は素数ではありません。定義を確認してくださいね。",
        "3.14": "円周率。パイでも食べて落ち着いたらどうです？",
        "256": "2の8乗。8bitで表せる値の個数です（最大は255）。",
        "777": "確率論的にはただの数字ですが、おめでとうございます。",
        "9.8": "重力加速度。地球に縛られている証拠ですね。",
        "1192": "いい国作ろう？今は1185年説が有力ですよ。"
    ]
    
    private let defaultMessages: [String] = [
        "計算お疲れ様です。",
        "ふーん、そういう数字ですか。",
        "で？ って感じの数字ですね。"
    ]
    
    // MARK: - Initialization
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        initializeBadges()
        stats = load(EstimateStats.self, forKey: Keys.stats) ?? EstimateStats()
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
    
    // MARK: - Input Handling
    func input(key: String) {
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
            if operation != nil && !shouldResetDisplay {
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
    
    /// 見積もり入力中のキー操作。テンキーをそのまま使う
    private func inputEstimate(key: String) {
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
        case "=":
            submitEstimate()
            return
        case "C":
            // 入力があれば消す。空なら計算ごと取りやめる
            if estimateInput.isEmpty {
                clear()
                return
            }
            estimateInput = ""
        default:
            return
        }
        displayValue = estimateInput.isEmpty ? "?" : estimateInput
    }
    
    private func requestAnswer() {
        guard let op = operation else { return }
        let currentValue = Double(currentInput) ?? 0
        let isDivisionByZero = op == "÷" && currentValue == 0
        
        if estimateModeEnabled && !isDivisionByZero
            && EstimateJudge.shouldChallenge(lhs: previousValue, rhs: currentValue, operation: op) {
            isEstimating = true
            estimateInput = ""
            displayValue = "?"
            uzaoMessage = "\(formatResult(previousValue))\(op)\(formatResult(currentValue))、だいたい幾つ？ 入力して＝"
        } else {
            calculate()
        }
    }
    
    private func submitEstimate() {
        // 何も入力せずに答えは見せない
        guard let estimate = Double(estimateInput) else { return }
        isEstimating = false
        estimateInput = ""
        guard calculate(), let actual = Double(currentInput) else { return }
        
        let verdict = EstimateJudge.judge(estimate: estimate, actual: actual)
        stats.record(verdict)
        save(stats, forKey: Keys.stats)
        uzaoMessage = "予想 \(formatResult(estimate))：\(verdict.comment)"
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
    func calculate() -> Bool {
        guard let op = operation else { return false }
        
        let currentValue = Double(currentInput) ?? 0
        var result: Double = 0
        
        // 0で割る場合はエラー表示
        if op == "÷" && currentValue == 0 {
            showError(message: "0で割る？ 無限の彼方へどうぞ。")
            return false
        }
        
        switch op {
        case "+":
            result = previousValue + currentValue
        case "-":
            result = previousValue - currentValue
        case "×":
            result = previousValue * currentValue
        case "÷":
            result = previousValue / currentValue
        default:
            return false
        }
        
        guard result.isFinite else {
            showError(message: "大きすぎます。宇宙でも数えてます？")
            return false
        }
        
        // Format result
        let resultString = formatResult(result)
        displayValue = resultString
        currentInput = resultString
        
        // Update click count
        clickCount += 1
        checkClickerBadge()
        
        // Check for badges
        checkBadge(result: resultString)
        
        // Generate uzao message
        generateUzaoMessage(for: resultString)
        
        operation = nil
        shouldResetDisplay = true
        return true
    }
    
    private func showError(message: String) {
        displayValue = "エラー"
        currentInput = "0"
        uzaoMessage = message
        operation = nil
        shouldResetDisplay = true
    }
    
    private func formatResult(_ value: Double) -> String {
        if value == 0 { return "0" }
        if value.rounded() == value && abs(value) < 1e15 {
            return String(format: "%.0f", value)
        }
        // 有効数字10桁に丸める（0.1 + 0.2 は 0.3 になる）
        return String(format: "%.10g", value)
    }
    
    // MARK: - Uzao Message Generation
    private func generateUzaoMessage(for result: String) {
        if let message = uzaoMessages[result] {
            uzaoMessage = message
        } else {
            uzaoMessage = defaultMessages.randomElement() ?? "計算お疲れ様です。"
        }
    }
    
    // MARK: - Badge Checking
    func checkBadge(result: String) {
        guard let value = Double(result) else { return }
        
        // Check for prime number
        // 整数だけを対象にする（巨大な値の Int 変換はクラッシュし、素数判定も固まる）
        if value.rounded() == value && value >= 2 && value <= 1e12 && isPrime(Int(value)) {
            unlockBadge(type: .prime, message: "\(Int(value))は素数です。素晴らしい！")
        }
        
        // Check for soroban (same digits)
        if isSoroban(result) {
            unlockBadge(type: .soroban, message: "ゾロ目発見！\(result)")
        }
        
        // Check for physics constants
        if isPhysicsConstant(value) {
            unlockBadge(type: .physics, message: "物理定数を発見しました！")
        }
    }
    
    private func checkClickerBadge() {
        if clickCount >= 100 {
            unlockBadge(type: .clicker, message: "100回連続計算達成！")
        }
    }
    
    private func unlockBadge(type: BadgeType, message: String) {
        if let index = badges.firstIndex(where: { $0.type == type && !$0.isUnlocked }) {
            badges[index].isUnlocked = true
            badges[index].unlockedAt = Date()
            badges[index].unlockedMessage = message
            save(badges, forKey: Keys.badges)
        }
    }
    
    // MARK: - Helper Functions
    private func isPrime(_ n: Int) -> Bool {
        guard n >= 2 else { return false }
        guard n != 2 else { return true }
        guard n % 2 != 0 else { return false }
        
        var i = 3
        while i * i <= n {
            if n % i == 0 {
                return false
            }
            i += 2
        }
        return true
    }
    
    private func isSoroban(_ str: String) -> Bool {
        let digits = str.replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: "-", with: "")
        guard digits.count >= 2 else { return false }
        let firstChar = digits.first!
        return digits.allSatisfy { $0 == firstChar }
    }
    
    private func isPhysicsConstant(_ value: Double) -> Bool {
        // Check for common physics constants (with tolerance)
        let constants: [Double] = [3.14159, 2.71828, 9.8, 6.626, 1.602, 299792458]
        let tolerance = 0.002
        
        return constants.contains { abs($0 - value) < tolerance }
    }
    
    // MARK: - Clear
    func clear() {
        currentInput = "0"
        displayValue = "0"
        previousValue = 0
        operation = nil
        shouldResetDisplay = false
        isEstimating = false
        estimateInput = ""
        clickCount = 0
        uzaoMessage = "計算を始めましょう..."
    }
}
