//
//  Skin.swift
//  UzaoCalucurate
//
//  3D電卓の着せ替え。レベルで解放される。
//

import SwiftUI

nonisolated struct RGB: Equatable, Sendable {
    let r: Double, g: Double, b: Double
    init(_ r: Double, _ g: Double, _ b: Double) { self.r = r; self.g = g; self.b = b }
    var color: Color { Color(red: r, green: g, blue: b) }
    #if canImport(UIKit)
    var uiColor: UIColor { UIColor(red: r, green: g, blue: b, alpha: 1) }
    #endif
}

nonisolated struct Skin: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let unlockLevel: Int
    let body: RGB
    let numberKey: RGB
    let numberLabel: RGB
    let operatorKey: RGB
    let operatorLabel: RGB
    let functionKey: RGB
    let functionLabel: RGB
    let lcd: RGB
    let lcdText: RGB
    let uzao: RGB
    let background: RGB
    /// 0=つや消し 1=金属
    let metalness: Double
    /// 0=つるつる 1=ざらざら
    let roughness: Double
    /// キーがほんのり光る（ネオン系）
    let glow: Bool

    static let all: [Skin] = [
        Skin(id: "classic", name: "クラシック", unlockLevel: 1,
             body: RGB(0.85, 0.83, 0.78), numberKey: RGB(0.94, 0.94, 0.92), numberLabel: RGB(0.12, 0.12, 0.12),
             operatorKey: RGB(1.0, 0.58, 0.2), operatorLabel: RGB(1, 1, 1),
             functionKey: RGB(0.32, 0.32, 0.32), functionLabel: RGB(1, 1, 1),
             lcd: RGB(0.6, 0.7, 0.2), lcdText: RGB(0.1, 0.2, 0.05), uzao: RGB(1.0, 0.62, 0.25),
             background: RGB(0.16, 0.16, 0.17), metalness: 0.0, roughness: 0.55, glow: false),
        Skin(id: "midnight", name: "ミッドナイト", unlockLevel: 1,
             body: RGB(0.13, 0.16, 0.26), numberKey: RGB(0.22, 0.26, 0.38), numberLabel: RGB(0.9, 0.95, 1.0),
             operatorKey: RGB(0.2, 0.78, 0.92), operatorLabel: RGB(0.05, 0.1, 0.15),
             functionKey: RGB(0.35, 0.38, 0.5), functionLabel: RGB(1, 1, 1),
             lcd: RGB(0.08, 0.2, 0.24), lcdText: RGB(0.55, 0.95, 1.0), uzao: RGB(0.3, 0.8, 0.95),
             background: RGB(0.05, 0.06, 0.1), metalness: 0.1, roughness: 0.4, glow: false),
        Skin(id: "sakura", name: "さくら", unlockLevel: 3,
             body: RGB(0.98, 0.82, 0.86), numberKey: RGB(1.0, 0.95, 0.96), numberLabel: RGB(0.45, 0.2, 0.3),
             operatorKey: RGB(0.93, 0.45, 0.6), operatorLabel: RGB(1, 1, 1),
             functionKey: RGB(0.75, 0.55, 0.62), functionLabel: RGB(1, 1, 1),
             lcd: RGB(0.95, 0.9, 0.92), lcdText: RGB(0.5, 0.15, 0.3), uzao: RGB(0.95, 0.55, 0.7),
             background: RGB(0.3, 0.18, 0.22), metalness: 0.0, roughness: 0.5, glow: false),
        Skin(id: "matcha", name: "抹茶", unlockLevel: 6,
             body: RGB(0.47, 0.58, 0.33), numberKey: RGB(0.93, 0.9, 0.8), numberLabel: RGB(0.2, 0.25, 0.12),
             operatorKey: RGB(0.3, 0.4, 0.2), operatorLabel: RGB(0.95, 0.93, 0.85),
             functionKey: RGB(0.6, 0.45, 0.3), functionLabel: RGB(1, 1, 1),
             lcd: RGB(0.82, 0.85, 0.7), lcdText: RGB(0.15, 0.25, 0.1), uzao: RGB(0.55, 0.7, 0.35),
             background: RGB(0.12, 0.15, 0.1), metalness: 0.0, roughness: 0.7, glow: false),
        Skin(id: "metal", name: "メタル", unlockLevel: 10,
             body: RGB(0.72, 0.74, 0.77), numberKey: RGB(0.82, 0.83, 0.85), numberLabel: RGB(0.1, 0.1, 0.12),
             operatorKey: RGB(0.45, 0.47, 0.52), operatorLabel: RGB(1, 1, 1),
             functionKey: RGB(0.3, 0.31, 0.34), functionLabel: RGB(1, 1, 1),
             lcd: RGB(0.6, 0.66, 0.6), lcdText: RGB(0.08, 0.1, 0.08), uzao: RGB(0.75, 0.77, 0.8),
             background: RGB(0.1, 0.1, 0.11), metalness: 0.9, roughness: 0.3, glow: false),
        Skin(id: "gold", name: "ゴールド", unlockLevel: 15,
             body: RGB(0.95, 0.77, 0.35), numberKey: RGB(0.98, 0.88, 0.6), numberLabel: RGB(0.3, 0.2, 0.05),
             operatorKey: RGB(0.7, 0.45, 0.1), operatorLabel: RGB(1, 0.97, 0.85),
             functionKey: RGB(0.5, 0.35, 0.12), functionLabel: RGB(1, 0.95, 0.8),
             lcd: RGB(0.3, 0.25, 0.12), lcdText: RGB(1.0, 0.85, 0.4), uzao: RGB(1.0, 0.8, 0.3),
             background: RGB(0.12, 0.09, 0.04), metalness: 1.0, roughness: 0.25, glow: false),
        Skin(id: "neon", name: "ネオン", unlockLevel: 20,
             body: RGB(0.06, 0.06, 0.08), numberKey: RGB(0.12, 0.12, 0.16), numberLabel: RGB(0.3, 1.0, 0.9),
             operatorKey: RGB(0.9, 0.15, 0.7), operatorLabel: RGB(1, 1, 1),
             functionKey: RGB(0.25, 0.2, 0.5), functionLabel: RGB(0.9, 0.85, 1.0),
             lcd: RGB(0.02, 0.05, 0.05), lcdText: RGB(0.3, 1.0, 0.6), uzao: RGB(0.95, 0.2, 0.75),
             background: RGB(0.02, 0.01, 0.04), metalness: 0.2, roughness: 0.35, glow: true),
        Skin(id: "retro", name: "レトロ木目", unlockLevel: 26,
             body: RGB(0.45, 0.3, 0.18), numberKey: RGB(0.92, 0.88, 0.78), numberLabel: RGB(0.25, 0.15, 0.08),
             operatorKey: RGB(0.75, 0.3, 0.15), operatorLabel: RGB(1, 0.95, 0.88),
             functionKey: RGB(0.3, 0.2, 0.12), functionLabel: RGB(0.95, 0.9, 0.8),
             lcd: RGB(0.2, 0.08, 0.05), lcdText: RGB(1.0, 0.45, 0.2), uzao: RGB(0.85, 0.55, 0.3),
             background: RGB(0.14, 0.09, 0.05), metalness: 0.0, roughness: 0.85, glow: false),
        Skin(id: "gaming", name: "ゲーミング", unlockLevel: 33,
             body: RGB(0.18, 0.1, 0.3), numberKey: RGB(0.28, 0.18, 0.45), numberLabel: RGB(0.95, 0.9, 1.0),
             operatorKey: RGB(0.3, 0.95, 0.4), operatorLabel: RGB(0.05, 0.15, 0.05),
             functionKey: RGB(1.0, 0.3, 0.3), functionLabel: RGB(1, 1, 1),
             lcd: RGB(0.05, 0.02, 0.1), lcdText: RGB(0.8, 0.5, 1.0), uzao: RGB(0.6, 0.35, 1.0),
             background: RGB(0.04, 0.02, 0.08), metalness: 0.3, roughness: 0.3, glow: true),
        Skin(id: "premium", name: "ウザオ・プレミアム", unlockLevel: 40,
             body: RGB(0.97, 0.97, 0.98), numberKey: RGB(1, 1, 1), numberLabel: RGB(0.15, 0.15, 0.2),
             operatorKey: RGB(0.95, 0.6, 0.15), operatorLabel: RGB(1, 1, 1),
             functionKey: RGB(0.85, 0.82, 0.95), functionLabel: RGB(0.3, 0.25, 0.5),
             lcd: RGB(0.12, 0.12, 0.16), lcdText: RGB(1.0, 0.75, 0.35), uzao: RGB(1.0, 0.85, 0.4),
             background: RGB(0.08, 0.08, 0.12), metalness: 0.4, roughness: 0.15, glow: true),
    ]

    static let `default` = all[0]

    static func skin(id: String) -> Skin {
        all.first { $0.id == id } ?? .default
    }

    func isUnlocked(atLevel level: Int) -> Bool {
        level >= unlockLevel
    }
}
