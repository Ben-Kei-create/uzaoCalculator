//
//  AppSettings.swift
//  UzaoCalucurate
//
//  設定の保存キー（@AppStorage と共通で使う）と、キーを押した時の手ごたえ（振動・クリック音）。
//

import SwiftUI
import AudioToolbox
#if canImport(UIKit)
import UIKit
#endif

enum SettingsKey {
    static let use3D = "use3D"
    static let tilt = "tiltEnabled"
    static let haptics = "hapticsEnabled"
    static let keySound = "keySoundEnabled"
    static let skin = "selectedSkin"
    static let onboarded = "hasSeenOnboarding"
}

enum Feedback {
    private static var defaults: UserDefaults { .standard }

    private static func isOn(_ key: String, default value: Bool) -> Bool {
        defaults.object(forKey: key) as? Bool ?? value
    }

    /// キーを押した時
    static func keyTap() {
        if isOn(SettingsKey.haptics, default: true) {
            #if canImport(UIKit)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            #endif
        }
        if isOn(SettingsKey.keySound, default: false) {
            // iOS 標準のキーボードのクリック音（音源ファイルは同梱しない）
            AudioServicesPlaySystemSound(1104)
        }
    }

    /// 見積もり判定が出た時
    static func verdict(_ verdict: EstimateVerdict) {
        guard isOn(SettingsKey.haptics, default: true) else { return }
        #if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        switch verdict {
        case .exact, .close: generator.notificationOccurred(.success)
        case .fair: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .rough: generator.notificationOccurred(.warning)
        case .off: generator.notificationOccurred(.error)
        }
        #endif
    }

    /// バッジ・レベルアップ
    static func celebrate() {
        guard isOn(SettingsKey.haptics, default: true) else { return }
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }

    static func poke() {
        guard isOn(SettingsKey.haptics, default: true) else { return }
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        #endif
    }
}
