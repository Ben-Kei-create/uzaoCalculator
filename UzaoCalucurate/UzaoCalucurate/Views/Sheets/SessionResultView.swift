//
//  SessionResultView.swift
//  UzaoCalucurate
//
//  ドリル・今日の5問・60秒チャレンジの結果。
//

import SwiftUI

struct SessionResultView: View {
    let result: SessionResult
    let onRetry: () -> Void
    let onClose: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack {
            SheetStyle.background.ignoresSafeArea()
            VStack(spacing: 18) {
                Text(result.mode.label)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.gray)

                Text(result.mode == .timeAttack ? "\(result.passes)問合格" : "\(result.passes) / \(result.total)")
                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .scaleEffect(appeared ? 1 : 0.6)
                    .opacity(appeared ? 1 : 0)

                if result.isNewBest {
                    Text("自己ベスト更新！")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundColor(.yellow)
                }
                if result.isPractice {
                    Text("今日はもう解答済みなので、記録には残りません")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }

                HStack(spacing: 6) {
                    ForEach(Array(result.verdicts.prefix(30).enumerated()), id: \.offset) { _, verdict in
                        Circle()
                            .fill(verdict.isPass ? Color.green : Color.red.opacity(0.7))
                            .frame(width: 12, height: 12)
                    }
                }
                .accessibilityHidden(true)

                Text("「\(result.comment)」")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                VStack(spacing: 4) {
                    Text(result.bestLabel)
                    if result.xpGained > 0 {
                        Text("ボーナス +\(result.xpGained) XP").foregroundColor(SheetStyle.accent)
                    }
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.gray)

                VStack(spacing: 10) {
                    Button(action: onRetry) {
                        Text(result.mode == .daily ? "もう一度（練習）" : "もう一回")
                            .font(.system(size: 17, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(SheetStyle.accent))
                            .foregroundColor(.black)
                    }
                    Button(action: onClose) {
                        Text("電卓にもどる")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .foregroundColor(.white)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.top, 8)
            }
            .padding(.vertical, 24)
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { appeared = true }
        }
    }
}
