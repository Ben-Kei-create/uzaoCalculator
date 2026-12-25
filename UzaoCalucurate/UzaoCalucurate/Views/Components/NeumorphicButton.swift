//
//  NeumorphicButton.swift
//  UzaoCalculator
//
//  2D表示（3Dを切った時・VoiceOver 使用時）のキー。
//

import SwiftUI

struct NeumorphicButton: View {
    let label: String
    let color: Color
    var labelColor: Color = .black
    let action: () -> Void

    @State private var isPressed: Bool = false

    var body: some View {
        Button(action: {
            Feedback.keyTap()
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                isPressed = true
            }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 100_000_000)
                withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                    isPressed = false
                }
            }
            action()
        }) {
            Text(label == "-" ? "−" : label)
                .font(.system(size: 28, weight: .medium, design: .rounded))
                .foregroundColor(labelColor)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(color)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    isPressed ? Color.black.opacity(0.3) : Color.white.opacity(0.8),
                                    isPressed ? Color.white.opacity(0.8) : Color.black.opacity(0.3)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: isPressed ? Color.black.opacity(0.3) : Color.white.opacity(0.5),
                        radius: isPressed ? 1 : 3, x: isPressed ? 2 : -2, y: isPressed ? 2 : -2)
                .shadow(color: isPressed ? Color.white.opacity(0.5) : Color.black.opacity(0.3),
                        radius: isPressed ? 1 : 3, x: isPressed ? -2 : 3, y: isPressed ? -2 : 3)
                .scaleEffect(isPressed ? 0.95 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel(Self.spokenName(for: label))
    }

    /// VoiceOver の読み上げ名
    static func spokenName(for label: String) -> String {
        switch label {
        case "C": return "クリア"
        case "±": return "プラスマイナス"
        case "%": return "パーセント"
        case "÷": return "割る"
        case "×": return "掛ける"
        case "-": return "引く"
        case "+": return "足す"
        case "=": return "イコール"
        case ".": return "小数点"
        default: return label
        }
    }
}

#Preview {
    HStack {
        NeumorphicButton(label: "7", color: Color(red: 0.9, green: 0.9, blue: 0.9)) {}
        NeumorphicButton(label: "+", color: Color(red: 1.0, green: 0.6, blue: 0.2), labelColor: .white) {}
        NeumorphicButton(label: "C", color: Color(red: 0.3, green: 0.3, blue: 0.3), labelColor: .white) {}
    }
    .frame(height: 70)
    .padding()
    .background(Color(red: 0.2, green: 0.2, blue: 0.2))
}
