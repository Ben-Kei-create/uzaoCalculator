//
//  ClassicCalculatorView.swift
//  UzaoCalucurate
//
//  3Dを切った時・VoiceOver を使っている時の2D電卓。中身（UzaoBrain）は3Dと同じ。
//

import SwiftUI

struct ClassicCalculatorView: View {
    @ObservedObject var brain: UzaoBrain
    let skin: Skin
    let status: String

    var body: some View {
        VStack(spacing: 16) {
            DualLCDView(uzaoMessage: brain.uzaoMessage, displayValue: brain.displayValue, status: status,
                        isNew: brain.isNewLine, lcdColor: skin.lcd.color, textColor: skin.lcdText.color)
                .padding(.top, 16)

            GeometryReader { geometry in
                let spacing: CGFloat = 10
                let width = (geometry.size.width - spacing * 3) / 4
                let height = (geometry.size.height - spacing * 4) / 5
                VStack(spacing: spacing) {
                    ForEach(Array(CalculatorScene.keyRows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: spacing) {
                            ForEach(row, id: \.self) { key in
                                let colors = colors(for: key)
                                NeumorphicButton(label: key, color: colors.0, labelColor: colors.1) {
                                    brain.input(key: key)
                                }
                                .frame(width: key == "0" ? width * 2 + spacing : width, height: height)
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(skin.body.color)
                .shadow(color: .black.opacity(0.45), radius: 18, x: 0, y: 10)
        )
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private func colors(for key: String) -> (Color, Color) {
        switch key {
        case "+", "-", "×", "÷", "=": return (skin.operatorKey.color, skin.operatorLabel.color)
        case "C", "±", "%": return (skin.functionKey.color, skin.functionLabel.color)
        default: return (skin.numberKey.color, skin.numberLabel.color)
        }
    }
}
