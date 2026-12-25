//
//  DualLCDView.swift
//  UzaoCalculator
//
//  2D表示の液晶（上段：ウザオのひとこと、下段：計算結果）。
//

import SwiftUI

struct DualLCDView: View {
    let uzaoMessage: String
    let displayValue: String
    var status: String = ""
    var isNew: Bool = false
    var lcdColor: Color = Color(red: 0.6, green: 0.7, blue: 0.2)
    var textColor: Color = Color(red: 0.1, green: 0.2, blue: 0.05)

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .topTrailing) {
                lcdBackground
                Text(uzaoMessage)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(textColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .padding(.trailing, isNew ? 40 : 0)
                if isNew {
                    Text("NEW")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.red))
                        .padding(6)
                        .accessibilityLabel("新しいセリフ")
                }
            }
            .frame(height: 64)
            .accessibilityElement(children: .combine)

            ZStack(alignment: .topLeading) {
                lcdBackground
                Text(status)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(textColor.opacity(0.85))
                    .padding(8)
                Text(displayValue)
                    .font(.system(size: 52, weight: .light, design: .monospaced))
                    .foregroundColor(textColor)
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                    .accessibilityLabel("表示 \(displayValue)")
            }
            .frame(height: 84)
        }
    }

    private var lcdBackground: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(lcdColor)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.black.opacity(0.3), lineWidth: 2))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .fill(LinearGradient(colors: [Color.black.opacity(0.2), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .blur(radius: 4)
                    .offset(x: 2, y: 2)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            )
    }
}

#Preview {
    DualLCDView(uzaoMessage: "計算お疲れ様です。", displayValue: "12345.67", status: "3コンボ", isNew: true)
        .padding()
        .background(Color(red: 0.2, green: 0.2, blue: 0.2))
}
